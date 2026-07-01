// tests/firewall_test.go — Terratest unit tests for stratum-factory-gcp-firewall.
//
// Run locally:
//
//	cd tests && go mod tidy && go test -v -timeout 10m ./...
//
// Tests are credential-free:
//   - Positive tests use `tofu validate` (static analysis, no API calls).
//   - Negative tests use InitAndPlanE with invalid var values (validation fires before provider auth).
package test

import (
	"fmt"
	"os"
	"path/filepath"
	"strings"
	"testing"

	"github.com/gruntwork-io/terratest/modules/terraform"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

const validNetwork = "https://www.googleapis.com/compute/v1/projects/stratum-dev-sandbox/global/networks/stratum-dev-vpc"

// sampleRules returns a valid set of firewall_rules covering INGRESS and EGRESS for positive tests.
func sampleRules() []interface{} {
	return []interface{}{
		map[string]interface{}{
			"name":        "allow-internal",
			"direction":   "INGRESS",
			"priority":    float64(1000),
			"description": "Allow internal STRATUM service communication",
			"allow": []interface{}{
				map[string]interface{}{"protocol": "tcp", "ports": []interface{}{"22", "830", "57400"}},
				map[string]interface{}{"protocol": "udp", "ports": []interface{}{"161", "162"}},
			},
			"deny":               []interface{}{},
			"source_ranges":      []interface{}{"10.100.0.0/24"},
			"destination_ranges": []interface{}{},
			"source_tags":        []interface{}{},
			"target_tags":        []interface{}{},
		},
		map[string]interface{}{
			"name":        "allow-egress-https",
			"direction":   "EGRESS",
			"priority":    float64(1000),
			"description": "Allow HTTPS egress",
			"allow": []interface{}{
				map[string]interface{}{"protocol": "tcp", "ports": []interface{}{"443"}},
			},
			"deny":               []interface{}{},
			"source_ranges":      []interface{}{},
			"destination_ranges": []interface{}{"0.0.0.0/0"},
			"source_tags":        []interface{}{},
			"target_tags":        []interface{}{},
		},
	}
}

func moduleDir(t *testing.T) string {
	t.Helper()
	root, err := filepath.Abs("..")
	require.NoError(t, err)
	return root
}

func tofuOptions(t *testing.T, vars map[string]interface{}) *terraform.Options {
	t.Helper()
	return &terraform.Options{
		TerraformDir:    moduleDir(t),
		TerraformBinary: "tofu",
		Vars:            vars,
		NoColor:         true,
	}
}

func printReport(t *testing.T, rows [][]string) {
	t.Helper()
	header := fmt.Sprintf("%-60s %-10s %s", "Test", "Result", "Detail")
	sep := strings.Repeat("─", 100)
	t.Log("\n" + sep)
	t.Log("  STRATUM-FACTORY — GCP Firewall Module Test Report")
	t.Log(sep)
	t.Log(header)
	t.Log(sep)
	for _, row := range rows {
		t.Logf("  %-60s %-10s %s", row[0], row[1], row[2])
	}
	t.Log(sep)
	if summaryFile := os.Getenv("GITHUB_STEP_SUMMARY"); summaryFile != "" {
		f, err := os.OpenFile(summaryFile, os.O_APPEND|os.O_WRONLY, 0644)
		if err != nil {
			return
		}
		defer f.Close()
		fmt.Fprintln(f, "## GCP Firewall Module Test Report")
		fmt.Fprintln(f, "| Test | Result | Detail |")
		fmt.Fprintln(f, "|------|--------|--------|")
		for _, row := range rows {
			fmt.Fprintf(f, "| %s | %s | %s |\n", row[0], row[1], row[2])
		}
	}
}

// TestFirewallValidate verifies that tofu validate succeeds for a valid set of rules.
func TestFirewallValidate(t *testing.T) {
	t.Parallel()
	opts := tofuOptions(t, map[string]interface{}{
		"environment":    "dev",
		"project_id":     "stratum-dev-sandbox",
		"name_prefix":    "stratum-dev",
		"network":        validNetwork,
		"firewall_rules": sampleRules(),
	})
	terraform.Init(t, opts)
	_, err := terraform.RunTerraformCommandE(t, opts, "validate")
	result, detail := "✅ PASS", "validate completed"
	if err != nil {
		result, detail = "❌ FAIL", err.Error()
	}
	printReport(t, [][]string{{"FirewallValidate", result, detail}})
	require.NoError(t, err, "tofu validate must pass for valid inputs")
}

// TestFirewallEmptyRulesValidate verifies that validate succeeds with firewall_rules=[].
func TestFirewallEmptyRulesValidate(t *testing.T) {
	t.Parallel()
	opts := tofuOptions(t, map[string]interface{}{
		"environment":    "dev",
		"project_id":     "stratum-dev-sandbox",
		"name_prefix":    "stratum-dev",
		"network":        validNetwork,
		"firewall_rules": []interface{}{},
	})
	terraform.Init(t, opts)
	_, err := terraform.RunTerraformCommandE(t, opts, "validate")
	result, detail := "✅ PASS", "validate passes with empty firewall_rules"
	if err != nil {
		result, detail = "❌ FAIL", err.Error()
	}
	printReport(t, [][]string{{"FirewallEmptyRulesValidate", result, detail}})
	require.NoError(t, err, "tofu validate must pass with firewall_rules=[]")
}

// TestFirewallRejectsInvalidEnvironment verifies that an invalid environment is rejected.
func TestFirewallRejectsInvalidEnvironment(t *testing.T) {
	t.Parallel()
	opts := tofuOptions(t, map[string]interface{}{
		"environment": "production",
		"project_id":  "stratum-dev-sandbox",
		"name_prefix": "stratum-dev",
		"network":     validNetwork,
	})
	_, err := terraform.InitAndPlanE(t, opts)
	result, detail := "✅ PASS", "plan correctly rejected invalid environment"
	if err == nil {
		result, detail = "❌ FAIL", "plan should have failed"
	}
	printReport(t, [][]string{{"FirewallRejectsInvalidEnvironment", result, detail}})
	assert.Error(t, err, "must reject environment='production'")
}

// TestFirewallRejectsInvalidNamePrefix verifies that a name_prefix starting with a digit is rejected.
func TestFirewallRejectsInvalidNamePrefix(t *testing.T) {
	t.Parallel()
	opts := tofuOptions(t, map[string]interface{}{
		"environment": "dev",
		"project_id":  "stratum-dev-sandbox",
		"name_prefix": "1bad",
		"network":     validNetwork,
	})
	_, err := terraform.InitAndPlanE(t, opts)
	result, detail := "✅ PASS", "plan correctly rejected name_prefix starting with digit"
	if err == nil {
		result, detail = "❌ FAIL", "plan should have failed"
	}
	printReport(t, [][]string{{"FirewallRejectsInvalidNamePrefix", result, detail}})
	assert.Error(t, err, "must reject name_prefix='1bad'")
}

// TestFirewallRejectsInvalidDirection verifies that an invalid direction is rejected.
func TestFirewallRejectsInvalidDirection(t *testing.T) {
	t.Parallel()
	opts := tofuOptions(t, map[string]interface{}{
		"environment": "dev",
		"project_id":  "stratum-dev-sandbox",
		"name_prefix": "stratum-dev",
		"network":     validNetwork,
		"firewall_rules": []interface{}{
			map[string]interface{}{
				"name":      "bad-rule",
				"direction": "BIDIRECTIONAL",
				"allow":     []interface{}{map[string]interface{}{"protocol": "tcp", "ports": []interface{}{"22"}}},
			},
		},
	})
	_, err := terraform.InitAndPlanE(t, opts)
	result, detail := "✅ PASS", "plan correctly rejected invalid direction"
	if err == nil {
		result, detail = "❌ FAIL", "plan should have failed"
	}
	printReport(t, [][]string{{"FirewallRejectsInvalidDirection", result, detail}})
	assert.Error(t, err, "must reject direction='BIDIRECTIONAL'")
}

// TestFirewallRejectsRuleWithNoAllowNoDeny verifies that a rule without allow or deny is rejected.
func TestFirewallRejectsRuleWithNoAllowNoDeny(t *testing.T) {
	t.Parallel()
	opts := tofuOptions(t, map[string]interface{}{
		"environment": "dev",
		"project_id":  "stratum-dev-sandbox",
		"name_prefix": "stratum-dev",
		"network":     validNetwork,
		"firewall_rules": []interface{}{
			map[string]interface{}{
				"name":          "bad-rule",
				"direction":     "INGRESS",
				"allow":         []interface{}{},
				"deny":          []interface{}{},
				"source_ranges": []interface{}{"10.0.0.0/8"},
			},
		},
	})
	_, err := terraform.InitAndPlanE(t, opts)
	result, detail := "✅ PASS", "plan correctly rejected rule with no allow or deny"
	if err == nil {
		result, detail = "❌ FAIL", "plan should have failed"
	}
	printReport(t, [][]string{{"FirewallRejectsRuleWithNoAllowNoDeny", result, detail}})
	assert.Error(t, err, "must reject rule with neither allow nor deny")
}

// TestFirewallRejectsInvalidSourceCidr verifies that an invalid CIDR in source_ranges is rejected.
func TestFirewallRejectsInvalidSourceCidr(t *testing.T) {
	t.Parallel()
	opts := tofuOptions(t, map[string]interface{}{
		"environment": "dev",
		"project_id":  "stratum-dev-sandbox",
		"name_prefix": "stratum-dev",
		"network":     validNetwork,
		"firewall_rules": []interface{}{
			map[string]interface{}{
				"name":          "bad-cidr",
				"direction":     "INGRESS",
				"allow":         []interface{}{map[string]interface{}{"protocol": "tcp", "ports": []interface{}{"22"}}},
				"source_ranges": []interface{}{"not-a-cidr"},
			},
		},
	})
	_, err := terraform.InitAndPlanE(t, opts)
	result, detail := "✅ PASS", "plan correctly rejected invalid CIDR in source_ranges"
	if err == nil {
		result, detail = "❌ FAIL", "plan should have failed"
	}
	printReport(t, [][]string{{"FirewallRejectsInvalidSourceCidr", result, detail}})
	assert.Error(t, err, "must reject invalid CIDR in source_ranges")
}

// TestFirewallRejectsInvalidRuleName verifies that a rule name starting with a digit is rejected.
func TestFirewallRejectsInvalidRuleName(t *testing.T) {
	t.Parallel()
	opts := tofuOptions(t, map[string]interface{}{
		"environment": "dev",
		"project_id":  "stratum-dev-sandbox",
		"name_prefix": "stratum-dev",
		"network":     validNetwork,
		"firewall_rules": []interface{}{
			map[string]interface{}{
				"name":          "1bad-rule-name",
				"direction":     "INGRESS",
				"allow":         []interface{}{map[string]interface{}{"protocol": "tcp", "ports": []interface{}{"22"}}},
				"source_ranges": []interface{}{"10.0.0.0/8"},
			},
		},
	})
	_, err := terraform.InitAndPlanE(t, opts)
	result, detail := "✅ PASS", "plan correctly rejected rule name starting with digit"
	if err == nil {
		result, detail = "❌ FAIL", "plan should have failed"
	}
	printReport(t, [][]string{{"FirewallRejectsInvalidRuleName", result, detail}})
	assert.Error(t, err, "must reject rule name='1bad-rule-name'")
}

// TestNoTerraformBinary verifies that no .tf file references the `terraform` binary.
func TestNoTerraformBinary(t *testing.T) {
	t.Parallel()
	tfFiles, _ := filepath.Glob("../*.tf")
	issues := []string{}
	for _, f := range tfFiles {
		content, err := os.ReadFile(f)
		require.NoError(t, err)
		lines := strings.Split(string(content), "\n")
		for i, line := range lines {
			trimmed := strings.TrimSpace(line)
			if strings.Contains(trimmed, "terraform") &&
				!strings.HasPrefix(trimmed, "#") &&
				!strings.HasPrefix(trimmed, "//") &&
				trimmed != "terraform {" &&
				!strings.HasPrefix(trimmed, "required_version") &&
				!strings.HasPrefix(trimmed, "required_providers") &&
				!strings.HasPrefix(trimmed, "backend") &&
				!strings.Contains(trimmed, "TerraformBinary") {
				if strings.Contains(trimmed, "\"terraform\"") || strings.Contains(trimmed, "`terraform`") {
					issues = append(issues, fmt.Sprintf("%s:%d: %s", f, i+1, trimmed))
				}
			}
		}
	}
	result, detail := "✅ PASS", "no terraform binary references found"
	if len(issues) > 0 {
		result, detail = "❌ FAIL", fmt.Sprintf("found: %v", issues)
	}
	printReport(t, [][]string{{"NoTerraformBinary", result, detail}})
	assert.Empty(t, issues, "no .tf file should reference the 'terraform' binary")
}
