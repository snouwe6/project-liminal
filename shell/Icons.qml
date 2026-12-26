pragma Singleton
import Quickshell

// An app's icon by name. One that is missing becomes a quiet shape of our own instead of Qt's
// pink squares.
Singleton {
  function path(name: string, otherwise = "app"): string {
    return (name && Quickshell.iconPath(name, true)) || Qt.resolvedUrl("assets/" + otherwise + ".svg");
  }
}
