module "kasmvnc" {
  count               = data.coder_workspace.me.start_count
  source              = "registry.coder.com/coder/kasmvnc/coder"
  version             = "1.3.1"
  agent_id            = coder_agent.main.id
  desktop_environment = "xfce"
  kasm_version        = "1.4.0"
  port                = 6800
}