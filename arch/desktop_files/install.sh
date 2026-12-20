#!/usr/bin/env bash

for f in $(find $DOTFILES/arch/desktop_files/desktop_entries -mindepth 1 -name "*.desktop"); do
  ln -sf $f $HOME/.local/share/applications/$(basename $f)
done

cp -f ./icons/* ~/.local/share/icons/webapps/



update-desktop-database ~/.local/share/applications/
