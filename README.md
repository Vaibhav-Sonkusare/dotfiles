# 🐧 Vaibhav's Arch Linux Dotfiles

Welcome to my personal configuration files. I use **Arch Linux** with **Hyprland** for a fast, keyboard-centric workflow.

## 🛠️ System Specs
* **OS:** Arch Linux
* **WM:** Hyprland (Wayland)
* **Bar:** Waybar
* **Notifications:** SwayNC

## 📦 Management with GNU Stow
These dotfiles are managed using **GNU Stow**. This allows for a modular setup where all configs are kept in a central directory and symlinked to their proper locations.

### Prerequisites
Ensure you have `stow` and `git` installed:

`sudo pacman -S stow git`

### Installation

1. **Clone the repository** into your home directory:
   
   `git clone https://github.com/YOUR_USERNAME/dotfiles.git ~/dotfiles`
   
   `cd ~/dotfiles`

2. **Symlink the configurations** using Stow:

   `stow hypr`
   
   `stow waybar`
   
   `stow swaync`

## ⚠️ Important Note
If you encounter a "conflict" error, it means a file already exists at the destination. Move or delete the existing file in `~/.config/` and run the `stow` command again.

## ⚖️ License
This project is licensed under the MIT License.
