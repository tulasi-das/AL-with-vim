# vim-al-developer

Vim configuration for Microsoft Dynamics 365 Business Central AL development on WSL Ubuntu.

## Features

- Microsoft AL Language Server integration using vim-lsp
- AL namespace semantic-token compatibility fix
- Automatic Microsoft AL extension host discovery
- ALTool build and publish commands
- F5: Build and publish
- F6: Build
- F7: Workspace
- F8: Publish
- Git Fugitive integration
- GitGutter integration
- NERDTree file explorer
- Absolute file path and Git branch in status line

## Requirements

- Vim 8.2+
- WSL Ubuntu
- VS Code with Remote - WSL
- Microsoft AL Language extension installed in WSL
- .NET SDK
- Microsoft ALTool
- Git

## Installation

Install the required Vim plugins with vim-plug:

```vim
Plug 'prabirshrestha/vim-lsp'
Plug 'tpope/vim-fugitive'
Plug 'airblade/vim-gitgutter'
Plug 'tpope/vim-commentary'
Plug 'preservim/nerdtree'
