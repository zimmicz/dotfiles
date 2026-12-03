package main

import "testing"

func TestAdrVerdict(t *testing.T) {
	cases := []struct{ name, plan, want string }{
		{"create", "## Plan\n\n## ADR\n\nCREATE: Module paths\n\ntext", "CREATE: Module paths"},
		{"skip bullet", "## ADR\n- SKIP: not hard to reverse\n", "SKIP: not hard to reverse"},
		{"missing section", "## Plan\nsteps\n", ""},
		{"garbage under heading", "## ADR\nsomething else\n", ""},
		{"empty section", "## ADR\n", ""},
	}
	for _, c := range cases {
		if got := adrVerdict(c.plan); got != c.want {
			t.Errorf("%s: got %q want %q", c.name, got, c.want)
		}
	}
}
