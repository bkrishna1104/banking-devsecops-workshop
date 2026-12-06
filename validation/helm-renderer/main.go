// Minimal offline Helm-template renderer used ONLY to validate the project's charts when the real
// helm binary is unavailable. It uses Go's text/template (the engine Helm uses) plus the subset of
// Sprig/Helm functions the charts call. Usage:
//   helmrender <chartDir> <values.json> <release> <namespace>
package main

import (
	"bytes"
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"os"
	"path/filepath"
	"sort"
	"strconv"
	"strings"
	"text/template"
)

func toString(v interface{}) string {
	switch t := v.(type) {
	case nil:
		return ""
	case string:
		return t
	case float64:
		if t == float64(int64(t)) {
			return strconv.FormatInt(int64(t), 10)
		}
		return strconv.FormatFloat(t, 'f', -1, 64)
	default:
		return fmt.Sprint(t)
	}
}

func empty(v interface{}) bool {
	switch t := v.(type) {
	case nil:
		return true
	case string:
		return t == ""
	case bool:
		return !t
	case float64:
		return t == 0
	case int:
		return t == 0
	case map[string]interface{}:
		return len(t) == 0
	case []interface{}:
		return len(t) == 0
	}
	return false
}

func needsQuote(s string) bool {
	if s == "" {
		return true
	}
	lower := strings.ToLower(s)
	switch lower {
	case "true", "false", "yes", "no", "on", "off", "null", "~", "y", "n":
		return true
	}
	if _, err := strconv.ParseFloat(s, 64); err == nil {
		return true
	}
	if strings.ContainsAny(s[:1], "-?:,[]{}#&*!|>'\"%@` ") {
		return true
	}
	if strings.Contains(s, ": ") || strings.Contains(s, " #") || strings.HasSuffix(s, ":") || strings.Contains(s, "\n") {
		return true
	}
	return false
}

func scalar(v interface{}) string {
	switch t := v.(type) {
	case nil:
		return "null"
	case bool:
		return strconv.FormatBool(t)
	case float64:
		return toString(t)
	case string:
		if needsQuote(t) {
			return strconv.Quote(t)
		}
		return t
	}
	return fmt.Sprint(v)
}

func writeMap(b *strings.Builder, m map[string]interface{}, ind int, firstInline bool) {
	keys := make([]string, 0, len(m))
	for k := range m {
		keys = append(keys, k)
	}
	sort.Strings(keys)
	for i, k := range keys {
		pad := strings.Repeat(" ", ind)
		if i == 0 && firstInline {
			pad = ""
		}
		key := scalar(k)
		switch t := m[k].(type) {
		case map[string]interface{}:
			if len(t) == 0 {
				fmt.Fprintf(b, "%s%s: {}\n", pad, key)
			} else {
				fmt.Fprintf(b, "%s%s:\n", pad, key)
				writeMap(b, t, ind+2, false)
			}
		case []interface{}:
			if len(t) == 0 {
				fmt.Fprintf(b, "%s%s: []\n", pad, key)
			} else {
				fmt.Fprintf(b, "%s%s:\n", pad, key)
				writeList(b, t, ind)
			}
		default:
			fmt.Fprintf(b, "%s%s: %s\n", pad, key, scalar(t))
		}
	}
}

func writeList(b *strings.Builder, l []interface{}, ind int) {
	pad := strings.Repeat(" ", ind)
	for _, item := range l {
		switch t := item.(type) {
		case map[string]interface{}:
			if len(t) == 0 {
				fmt.Fprintf(b, "%s- {}\n", pad)
			} else {
				fmt.Fprintf(b, "%s- ", pad)
				writeMap(b, t, ind+2, true)
			}
		case []interface{}:
			fmt.Fprintf(b, "%s-\n", pad)
			writeList(b, t, ind+2)
		default:
			fmt.Fprintf(b, "%s- %s\n", pad, scalar(t))
		}
	}
}

func toYAML(v interface{}) string {
	var b strings.Builder
	switch t := v.(type) {
	case map[string]interface{}:
		if len(t) == 0 {
			return "{}"
		}
		writeMap(&b, t, 0, false)
	case []interface{}:
		if len(t) == 0 {
			return "[]"
		}
		writeList(&b, t, 0)
	default:
		return scalar(t)
	}
	return strings.TrimSuffix(b.String(), "\n")
}

func indent(n int, s string) string {
	pad := strings.Repeat(" ", n)
	return pad + strings.ReplaceAll(s, "\n", "\n"+pad)
}

func main() {
	if len(os.Args) != 5 {
		fmt.Fprintln(os.Stderr, "usage: helmrender <chartDir> <values.json> <release> <namespace>")
		os.Exit(2)
	}
	chartDir, valuesFile, release, namespace := os.Args[1], os.Args[2], os.Args[3], os.Args[4]
	chartName := filepath.Base(chartDir)

	var values map[string]interface{}
	raw, err := os.ReadFile(valuesFile)
	if err != nil {
		panic(err)
	}
	if err := json.Unmarshal(raw, &values); err != nil {
		panic(err)
	}

	root := template.New("root")
	funcs := template.FuncMap{
		"toString":   toString,
		"toYaml":     toYAML,
		"lower":      strings.ToLower,
		"quote":      func(v ...interface{}) string { parts := []string{}; for _, x := range v { parts = append(parts, strconv.Quote(toString(x))) }; return strings.Join(parts, " ") },
		"default":    func(d interface{}, v ...interface{}) interface{} { if len(v) == 0 || empty(v[0]) { return d }; return v[0] },
		"trunc":      func(n int, s string) string { if len(s) > n { return s[:n] }; return s },
		"trimSuffix": func(suf, s string) string { return strings.TrimSuffix(s, suf) },
		"replace":    func(old, nw, s string) string { return strings.ReplaceAll(s, old, nw) },
		"sha256sum":  func(s string) string { h := sha256.Sum256([]byte(s)); return hex.EncodeToString(h[:]) },
		"indent":     indent,
		"nindent":    func(n int, s string) string { return "\n" + indent(n, s) },
		"required": func(msg string, v interface{}) (interface{}, error) {
			if empty(v) {
				return nil, fmt.Errorf("required: %s", msg)
			}
			return v, nil
		},
		"include": func(name string, data interface{}) (string, error) {
			var buf bytes.Buffer
			err := root.ExecuteTemplate(&buf, name, data)
			return buf.String(), err
		},
		"tpl": func(text string, data interface{}) (string, error) {
			c, err := root.Clone()
			if err != nil {
				return "", err
			}
			t, err := c.New("tpl").Parse(text)
			if err != nil {
				return "", err
			}
			var buf bytes.Buffer
			err = t.Execute(&buf, data)
			return strings.ReplaceAll(buf.String(), "<no value>", ""), err
		},
	}
	root.Funcs(funcs).Option("missingkey=zero")

	var names []string
	err = filepath.Walk(filepath.Join(chartDir, "templates"), func(p string, info os.FileInfo, err error) error {
		if err != nil || info.IsDir() {
			return err
		}
		rel, _ := filepath.Rel(chartDir, p)
		name := chartName + "/" + filepath.ToSlash(rel)
		content, _ := os.ReadFile(p)
		if _, perr := root.New(name).Parse(string(content)); perr != nil {
			return fmt.Errorf("parse %s: %w", name, perr)
		}
		names = append(names, name)
		return nil
	})
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
	sort.Strings(names)

	chartMeta := map[string]interface{}{"Name": chartName, "Version": "1.0.0", "AppVersion": "1.0.0"}
	failed := false
	for _, name := range names {
		base := filepath.Base(name)
		if strings.HasPrefix(base, "_") {
			continue
		}
		data := map[string]interface{}{
			"Values":  values,
			"Release": map[string]interface{}{"Name": release, "Namespace": namespace, "Revision": 1, "Service": "Helm", "IsInstall": true},
			"Chart":   chartMeta,
			"Template": map[string]interface{}{"Name": name, "BasePath": chartName + "/templates"},
		}
		var buf bytes.Buffer
		if err := root.ExecuteTemplate(&buf, name, data); err != nil {
			fmt.Fprintf(os.Stderr, "ERROR rendering %s: %v\n", name, err)
			failed = true
			continue
		}
		out := strings.ReplaceAll(buf.String(), "<no value>", "")
		if strings.TrimSpace(out) == "" {
			continue
		}
		if strings.HasSuffix(name, "NOTES.txt") {
			fmt.Fprintf(os.Stderr, "--- NOTES (%s) rendered OK, %d bytes\n", name, len(out))
			continue
		}
		fmt.Printf("---\n# Source: %s\n%s\n", name, strings.TrimSpace(out))
	}
	if failed {
		os.Exit(1)
	}
}
