{
  services.ollama = {
    enable = true;
    host = "0.0.0.0";
    loadModels = [ "qwen2.5:3b" ];
  };

  # Docker bridges change name when networks are recreated, so allow the whole Docker range (nftables backend).
  networking.firewall.extraInputRules = ''
    ip saddr 172.16.0.0/12 tcp dport 11434 accept
  '';
}
