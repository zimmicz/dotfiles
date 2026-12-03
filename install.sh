#!/bin/bash

CONFIG_DIR="/home/zimmi/.config"
DOTFILES_DIR="/home/zimmi/dotfiles"

mkdir -p ~/.claude/usage ${CONFIG_DIR}/systemd/user > /dev/null 2>&1
mkdir ${CONFIG_DIR}/i3 > /dev/null 2>&1
mkdir ${CONFIG_DIR}/i3blocks > /dev/null 2>&1
mkdir ${CONFIG_DIR}/nvim > /dev/null 2>&1
mkdir ${CONFIG_DIR}/vifm > /dev/null 2>&1
mkdir ${CONFIG_DIR}/dunst > /dev/null 2>&1
mkdir ${CONFIG_DIR}/bspwm > /dev/null 2>&1
mkdir ${CONFIG_DIR}/sxhkd > /dev/null 2>&1
mkdir ${CONFIG_DIR}/yabar > /dev/null 2>&1
mkdir ~/.tmuxloader-sessions > /dev/null 2>&1


# claude: user/ = personal, cleverfarm/ = work-scoped, sw-factory/skills = factory-only; every file symlinked to ~/.claude at same relative path,
# systemd/ units go to ~/.config/systemd/user, docs/ stays unlinked, repos/CLAUDE.md → ~/work/cleverfarm/repos (parent of all CF repos)
find ~/.claude ${CONFIG_DIR}/systemd/user ~/bin -xtype l \( -lname "${DOTFILES_DIR}/claude/*" -o -lname "${DOTFILES_DIR}/sw-factory/*" -o -lname "${DOTFILES_DIR}/bin/*" \) -delete 2>/dev/null
for scope in user cleverfarm; do
  for f in $(cd ${DOTFILES_DIR}/claude/${scope} && find * -type f ! -path 'docs/*' ! -path 'systemd/*'); do
    mkdir -p ~/.claude/$(dirname ${f})
    ln -sf ${DOTFILES_DIR}/claude/${scope}/${f} ~/.claude/${f}
  done
done
for f in $(cd ${DOTFILES_DIR}/sw-factory && find skills -type f); do
  mkdir -p ~/.claude/$(dirname ${f})
  ln -sf ${DOTFILES_DIR}/sw-factory/${f} ~/.claude/${f}
done
mkdir -p ~/work/cleverfarm/repos
ln -sf ${DOTFILES_DIR}/claude/repos/CLAUDE.md ~/work/cleverfarm/repos/CLAUDE.md
for u in ${DOTFILES_DIR}/claude/user/systemd/* ${DOTFILES_DIR}/sw-factory/systemd/*; do
  ln -sf ${u} ${CONFIG_DIR}/systemd/user/$(basename ${u})
done
systemctl --user daemon-reload && systemctl --user enable claude-reflection.timer read-it-later.timer

mkdir -p ~/bin
for f in ${DOTFILES_DIR}/bin/* ${DOTFILES_DIR}/sw-factory/bin/*; do
  ln -sf ${f} ~/bin/$(basename ${f})
done
rm -f ~/bin/triage-dash
(cd ${DOTFILES_DIR}/sw-factory/dash && go build -o ~/bin/factory-dash .) \
  && systemctl --user enable factory-dash.service && systemctl --user restart factory-dash.service
mkdir -p ~/.local/share/applications
ln -sf ${DOTFILES_DIR}/sw-factory/applications/factory-dash.desktop ~/.local/share/applications/factory-dash.desktop

for d in ~/work/cleverfarm/repos/cf-farm-frontend ~/work/cleverfarm/repos/cf-knowledge-base; do
  (cd $d && { claude mcp get codegraph > /dev/null 2>&1 || claude mcp add -s local codegraph -- codegraph serve --mcp; })
done

ln -sf ${DOTFILES_DIR}/i3/config ${CONFIG_DIR}/i3/config
ln -sf ${DOTFILES_DIR}/i3blocks/config ${CONFIG_DIR}/i3blocks/config
ln -sf ${DOTFILES_DIR}/i3blocks/battery ${CONFIG_DIR}/i3blocks/battery
ln -sf ${DOTFILES_DIR}/i3blocks/keyboard-layout ${CONFIG_DIR}/i3blocks/keyboard-layout
ln -sf ${DOTFILES_DIR}/vifm/vifmrc ${CONFIG_DIR}/vifm/vifmrc
ln -sf ${DOTFILES_DIR}/dunst/dunstrc ${CONFIG_DIR}/dunst/dunstrc
mkdir -p ${CONFIG_DIR}/autorandr
ln -sf ${DOTFILES_DIR}/autorandr/postswitch ${CONFIG_DIR}/autorandr/postswitch
for p in docked docked-igpu mobile mobile-igpu; do [ -d ${DOTFILES_DIR}/autorandr/$p ] && ln -sfn ${DOTFILES_DIR}/autorandr/$p ${CONFIG_DIR}/autorandr/$p; done

ln -sf ${DOTFILES_DIR}/redshift.conf ${CONFIG_DIR}/redshift.conf

ln -sf ${DOTFILES_DIR}/user-dirs.dirs ${CONFIG_DIR}/user-dirs.dirs

ln -sf ${DOTFILES_DIR}/bspwm/bspwmrc ${CONFIG_DIR}/bspwm/bspwmrc
ln -sf ${DOTFILES_DIR}/sxhkd/sxhkdrc ${CONFIG_DIR}/sxhkd/sxhkdrc
ln -sf ${DOTFILES_DIR}/yabar/yabar.conf ${CONFIG_DIR}/yabar/yabar.conf

mkdir -p ${CONFIG_DIR}/lazygit ${CONFIG_DIR}/mise
ln -sf ${DOTFILES_DIR}/lazygit/config.yml ${CONFIG_DIR}/lazygit/config.yml
ln -sf ${DOTFILES_DIR}/mise/config.toml ${CONFIG_DIR}/mise/config.toml

ln -sf ${DOTFILES_DIR}/ackrc ~/.ackrc
ln -sf ${DOTFILES_DIR}/gitconfig ~/.gitconfig
ln -sf ${DOTFILES_DIR}/gitignore ~/.gitignore
ln -sf ${DOTFILES_DIR}/gitattributes ~/.gitattributes
ln -sf ${DOTFILES_DIR}/psqlrc ~/.psqlrc
ln -sf ${DOTFILES_DIR}/tmux.conf ~/.tmux.conf
ln -sf ${DOTFILES_DIR}/tmuxloader ~/.tmuxloader
ln -sf ${DOTFILES_DIR}/xbindkeysrc ~/.xbindkeysrc
ln -sf ${DOTFILES_DIR}/xsessionrc ~/.xsessionrc
ln -sf ${DOTFILES_DIR}/zlogin ~/.zlogin
ln -sf ${DOTFILES_DIR}/zlogout ~/.zlogout
ln -sf ${DOTFILES_DIR}/zpreztorc ~/.zpreztorc
ln -sf ${DOTFILES_DIR}/zprofile ~/.zprofile
ln -sf ${DOTFILES_DIR}/zshenv ~/.zshenv
ln -sf ${DOTFILES_DIR}/zshrc ~/.zshrc

ln -sf ${DOTFILES_DIR}/tmuxloader-sessions/cartostory ~/.tmuxloader-sessions/cartostory
ln -sf ${DOTFILES_DIR}/tmuxloader-sessions/main ~/.tmuxloader-sessions/main

ln -sf ${DOTFILES_DIR}/npmrc ~/.npmrc

ln -sf ${DOTFILES_DIR}/nvim/init.lua ~/.config/nvim/init.lua
ln -sf ${DOTFILES_DIR}/nvim/lua ${CONFIG_DIR}/nvim/lua

[ -d ~/.kube-ps1 ] || git clone --depth 1 https://github.com/jonmosco/kube-ps1 ~/.kube-ps1
[ -d ~/.kubectx ] || git clone --depth 1 https://github.com/ahmetb/kubectx ~/.kubectx
mkdir -p ~/.local/bin ~/.zsh/completions
ln -sf ~/.kubectx/kubectx ~/.local/bin/kubectx
ln -sf ~/.kubectx/kubens ~/.local/bin/kubens
ln -sf ~/.kubectx/completion/_kubectx.zsh ~/.zsh/completions/_kubectx
ln -sf ~/.kubectx/completion/_kubens.zsh ~/.zsh/completions/_kubens

TMUX_VERSION=3.7b
TMUX_SHA256=92ac102a1f9b33b21d891a836b4b5b5c8c5d2eeac4bae4dfd34d565bbed598bf
if ! ~/.local/bin/tmux -V 2>/dev/null | grep -q "${TMUX_VERSION}"; then
  TM_TMP=$(mktemp -d)
  curl -fsSL -o ${TM_TMP}/tmux.gz https://github.com/mjakob-gh/build-static-tmux/releases/download/v${TMUX_VERSION}/tmux.linux-amd64.stripped.gz \
    && [ "$(sha256sum ${TM_TMP}/tmux.gz | cut -d' ' -f1)" = "${TMUX_SHA256}" ] \
    && gunzip ${TM_TMP}/tmux.gz \
    && install -m 755 ${TM_TMP}/tmux ~/.local/bin/tmux
  rm -rf ${TM_TMP}
fi

MERGIRAF_VERSION=0.20.0
MERGIRAF_SHA256=4341127da8d1da29eced669fbacc1e5d6e530115098de0b82cc9dc551a1acf37
if ! ~/.local/bin/mergiraf --version 2>/dev/null | grep -q "${MERGIRAF_VERSION}"; then
  MG_TMP=$(mktemp -d)
  curl -fsSL -o ${MG_TMP}/mergiraf.tar.gz https://codeberg.org/mergiraf/mergiraf/releases/download/v${MERGIRAF_VERSION}/mergiraf_x86_64-unknown-linux-gnu.tar.gz \
    && [ "$(sha256sum ${MG_TMP}/mergiraf.tar.gz | cut -d' ' -f1)" = "${MERGIRAF_SHA256}" ] \
    && tar -xzf ${MG_TMP}/mergiraf.tar.gz -C ${MG_TMP} \
    && install -m 755 ${MG_TMP}/mergiraf ~/.local/bin/mergiraf
  rm -rf ${MG_TMP}
fi
