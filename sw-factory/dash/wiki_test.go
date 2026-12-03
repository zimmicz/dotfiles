package main

import "testing"

func TestNumberLists(t *testing.T) {
	in := "Otázky:\n# *první*\npokračování\n➡️ doporučení\n# druhá\n\n# třetí\n\nText\n# znovu"
	want := "Otázky:\n1. *první*\npokračování\n➡️ doporučení\n2. druhá\n\n3. třetí\n\nText\n1. znovu"
	if got := numberLists(in); got != want {
		t.Fatalf("got %q", got)
	}
}

func TestNestedOptions(t *testing.T) {
	in := "# *Otázka?* kontext\n#* A: jedna\n#* *B: dvě* — proč\n# *Druhá?*\n#* *ano*\n#* ne"
	want := "1. **Otázka?** kontext\n   - A: jedna\n   - **B: dvě** — proč\n2. **Druhá?**\n   - **ano**\n   - ne"
	if got := wikiToMD(in); got != want {
		t.Fatalf("got %q", got)
	}
}
