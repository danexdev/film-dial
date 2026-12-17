local prefix = 'io.github.danexdev.filmdial.'
return {
    id = 'filmSimulationInfo',
    title = 'Film Dial',
    items = {
        prefix..'simulation', 'com.adobe.filename', 'com.adobe.rating',
        'com.adobe.separator',
        prefix..'range', prefix..'grain', prefix..'chrome', prefix..'blue',
        prefix..'balance', prefix..'shift',
        'com.adobe.separator',
        prefix..'highlights', prefix..'shadows', prefix..'color',
        prefix..'sharpness', prefix..'noise', prefix..'clarity',
        'com.adobe.separator', prefix..'source',
    },
}
