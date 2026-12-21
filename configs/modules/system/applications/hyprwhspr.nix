{ profile, ... }:

{
  services.hyprwhspr = {
    enable = true;
    users = [ "sponge" ];
  };
}
