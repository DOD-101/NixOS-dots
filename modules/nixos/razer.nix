{
  common,
  ...
}@args:
common.mkSimpleConfigModule "razer" {
  hardware.openrazer = {
    enable = true;
    users = [ "david" ];
  };
} args
