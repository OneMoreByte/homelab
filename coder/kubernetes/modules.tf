module "jetbrains" {
  count              = data.coder_workspace.me.start_count
  source             = "registry.coder.com/coder/jetbrains/coder"
  version            = "1.4.1"
  agent_id           = coder_agent.main.id
  agent_name         = null
  channel            = "release"
  download_base_link = "https://download.jetbrains.com"
  folder             = "/home/mediasvcs/homelab"
  major_version      = "latest"
  releases_base_link = "https://data.services.jetbrains.com"
  tooltip            = "You need to install [JetBrains Toolbox App](https://www.jetbrains.com/toolbox-app/) to use this button."
}

module "git-clone" {
  count             = data.coder_workspace.me.start_count
  source            = "registry.coder.com/coder/git-clone/coder"
  version           = "2.0.5"
  agent_id          = coder_agent.main.id
  base_dir          = ""
  branch_name       = ""
  folder_name       = ""
  post_clone_script = null
  pre_clone_script  = null
  url               = "https://github.com/OneMoreByte/homelab.git"
}

module "mise_install" {
  count    = data.coder_workspace.me.start_count
  source   = "registry.coder.com/droopy4096/mise-install/coder"
  version  = "1.0.0"
  agent_id = coder_agent.main.id
  repo_dir = module.git_clone[count.index].repo_dir
}

module "dotfiles" {
  count                   = data.coder_workspace.me.start_count
  source                  = "registry.coder.com/coder/dotfiles/coder"
  version                 = "1.4.2"
  agent_id                = coder_agent.main.id
  default_dotfiles_branch = ""
  default_dotfiles_uri    = ""
  description             = "Enter a URL for a [dotfiles repository](https://dotfiles.github.io) to personalize your workspace. Use an SSH URL (e.g. `git@host:user/repo`) if your Git provider restricts HTTPS cloning."
  dotfiles_branch         = null
  dotfiles_uri            = null
  manual_update           = false
  post_clone_script       = null
  user                    = null
}

module "vscode-web" {
  count                   = data.coder_workspace.me.start_count
  source                  = "registry.coder.com/coder/vscode-web/coder"
  version                 = "1.6.2"
  agent_id                = coder_agent.main.id
  accept_license          = true
  auto_install_extensions = false
  commit_id               = ""
  disable_trust           = false
  extensions_dir          = ""
  folder                  = ""
  offline                 = false
  platform                = ""
  port                    = 13338
  telemetry_level         = "error"
  use_cached              = false
  workspace               = ""
}

module "vscode-desktop" {
  count       = data.coder_workspace.me.start_count
  source      = "registry.coder.com/coder/vscode-desktop/coder"
  version     = "1.3.0"
  agent_id    = coder_agent.main.id
  folder      = ""
  open_recent = false
}

module "personalize" {
  count    = data.coder_workspace.me.start_count
  source   = "registry.coder.com/coder/personalize/coder"
  version  = "1.0.33"
  agent_id = coder_agent.main.id
  path     = "~/personalize"
}

module "kasmvnc" {
  count               = data.coder_workspace.me.start_count
  source              = "registry.coder.com/coder/kasmvnc/coder"
  version             = "1.3.1"
  agent_id            = coder_agent.main.id
  desktop_environment = "xfce"
  kasm_version        = "1.4.0"
  port                = 6800
}