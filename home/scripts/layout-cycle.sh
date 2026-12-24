umbriel msg workspace-set-layout toggle >/dev/null
layout=$(umbriel workspaces | sed -n 's/.*\[\([a-z]*\)\] (focused).*/\1/p')
case "$layout" in
  scrolling) icon="layout-columns" ;;
  dwindle) icon="layout-dashboard" ;;
  master) icon="layout-sidebar" ;;
  *) icon="stack-2" ;;
esac
noctalia msg osd-show "$icon" "${layout^}"
