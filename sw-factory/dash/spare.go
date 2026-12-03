package main

import (
	"encoding/json"
	"errors"
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"sync"
)

type spareProject struct {
	Dir    string
	Prompt string
}

type spareCfg struct {
	Lane     string
	Active   string
	Projects []spareProject
}

type spareProjectView struct {
	spareProject
	Ahead  int
	Last   string
	Base   string
	Exists bool
}

type spareView struct {
	Lane     string
	Active   string
	Projects []spareProjectView
	Headroom string
	Running  bool
	Since    string
	Log      []string
}

var spareMu sync.Mutex

func sparePath() string { return filepath.Join(stateDir, "spare.json") }

func loadSpare() spareCfg {
	c := spareCfg{Lane: "filler"}
	if b, err := os.ReadFile(sparePath()); err == nil {
		json.Unmarshal(b, &c)
	}
	if c.Lane != "pet" && c.Lane != "off" {
		c.Lane = "filler"
	}
	return c
}

func saveSpare(c spareCfg) error {
	b, err := json.MarshalIndent(c, "", "  ")
	if err != nil {
		return err
	}
	tmp := sparePath() + ".tmp"
	if err := os.WriteFile(tmp, b, 0o600); err != nil {
		return err
	}
	return os.Rename(tmp, sparePath())
}

func expandDir(d string) string {
	d = strings.TrimSpace(d)
	if d == "~" || strings.HasPrefix(d, "~/") {
		d = filepath.Join(os.Getenv("HOME"), d[1:])
	}
	return filepath.Clean(d)
}

func gitOut(dir string, args ...string) string {
	out, err := exec.Command("git", append([]string{"-C", dir}, args...)...).Output()
	if err != nil {
		return ""
	}
	return strings.TrimSpace(string(out))
}

func validSpare(c *spareCfg) error {
	if c.Lane != "filler" && c.Lane != "pet" && c.Lane != "off" {
		return fmt.Errorf("lane must be filler, pet or off")
	}
	seen := map[string]bool{}
	for i := range c.Projects {
		d := expandDir(c.Projects[i].Dir)
		if !filepath.IsAbs(d) {
			return fmt.Errorf("%q: absolute path or ~/… needed", c.Projects[i].Dir)
		}
		if _, err := os.Stat(filepath.Join(d, ".git")); err != nil {
			return fmt.Errorf("%s: not a git repo", d)
		}
		if seen[d] {
			return fmt.Errorf("%s: listed twice", d)
		}
		seen[d] = true
		c.Projects[i].Dir = d
	}
	c.Active = expandDir(c.Active)
	if c.Active == "." {
		c.Active = ""
	}
	if c.Active != "" && !seen[c.Active] {
		return errors.New("active project is not in the list")
	}
	if c.Lane == "pet" && c.Active == "" {
		return errors.New("lane pet needs an active project")
	}
	return nil
}

func spareState() spareView {
	c := loadSpare()
	v := spareView{Lane: c.Lane, Active: c.Active, Headroom: headroomStatus()}
	for _, p := range c.Projects {
		pv := spareProjectView{spareProject: p}
		if _, err := os.Stat(filepath.Join(p.Dir, ".git")); err == nil {
			pv.Exists = true
			if b := gitOut(p.Dir, "branch", "--show-current"); b != "spare" {
				pv.Base = b
			}
			for _, b := range []string{"main", "master"} {
				if pv.Base == "" && gitOut(p.Dir, "rev-parse", "-q", "--verify", "refs/heads/"+b) != "" {
					pv.Base = b
				}
			}
			if pv.Base != "" && gitOut(p.Dir, "rev-parse", "-q", "--verify", "refs/heads/spare") != "" {
				fmt.Sscan(gitOut(p.Dir, "rev-list", "--count", pv.Base+"..spare"), &pv.Ahead)
				pv.Last = gitOut(p.Dir, "log", "-1", "--format=%h %s · %cr", "spare")
			}
		}
		v.Projects = append(v.Projects, pv)
	}
	if out, _ := exec.Command("systemctl", "--user", "is-active", "sw-factory-pet-pet.service").Output(); strings.TrimSpace(string(out)) == "active" {
		v.Running = true
		o, _ := exec.Command("systemctl", "--user", "show", "-p", "ActiveEnterTimestamp", "--value", "sw-factory-pet-pet.service").Output()
		v.Since = strings.TrimSpace(string(o))
	}
	if b, err := os.ReadFile(filepath.Join(stateDir, "pet.log")); err == nil {
		lines := strings.Split(strings.TrimRight(string(b), "\n"), "\n")
		v.Log = lines[max(len(lines)-40, 0):]
	}
	return v
}
