return {
    LrSdkVersion = 12.0,
    LrSdkMinimumVersion = 6.0,
    LrToolkitIdentifier = 'io.github.danexdev.filmdial',
    LrPluginName = 'Film Dial',
    LrMetadataProvider = 'Metadata.lua',
    LrMetadataTagsetFactory = { 'Tagset.lua' },
    LrInitPlugin = 'Init.lua',
    LrForceInitPlugin = true,
    LrShutdownPlugin = 'Shutdown.lua',
    LrLibraryMenuItems = {
        { title = 'Film Dial — Loupe Info 2…', file = 'LoupeMenu.lua' },
        { title = 'Film Dial — Read Selected Photos', file = 'Selected.lua' },
        { title = 'Film Dial — Pause or Resume Auto Read', file = 'Toggle.lua' },
    },
    VERSION = { major = 1, minor = 1, revision = 0, build = 2 },
}
