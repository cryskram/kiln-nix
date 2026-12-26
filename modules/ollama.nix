{
  services.ollama = {
    enable = true;
    host = "0.0.0.0";
    loadModels = [
      "qwen2.5:3b"
      "gemma3:4b"
    ];
  };

  # Matched by interface: a 172.16.0.0/12 source rule would also admit any LAN that uses that range.
  networking.firewall.extraInputRules = ''
    iifname "docker0" tcp dport 11434 accept
    iifname "br-*" tcp dport 11434 accept
  '';
}
