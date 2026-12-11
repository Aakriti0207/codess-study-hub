String readerPath(String resourceId, {bool fullscreen = false}) =>
    '/reader/${Uri.encodeComponent(resourceId)}${fullscreen ? '?fullscreen=1' : ''}';
