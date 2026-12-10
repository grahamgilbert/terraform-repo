function handler(event) {
    var request = event.request;
    var redirectHeader = 'x-site-directory-redirect';
    var assetExtension = /\.(?:css|gif|gifbrew|html|ico|jpe?g|js|json|map|mobileconfig|pdf|png|svg|txt|webp|woff2?|xml|zip)$/i;

    // Accept the marker only when this function sets it.
    delete request.headers[redirectHeader];

    if (request.uri.endsWith('/')) {
        request.uri += 'index.html';
    } else if (!assetExtension.test(request.uri) && !request.uri.startsWith('/.well-known/')) {
        // Rewrite before the origin lookup, and redirect the viewer only if the index exists.
        if (!/^\/[\/\\]/.test(request.uri) && !/[\r\n\\]/.test(request.uri)) {
            request.headers[redirectHeader] = { value: request.uri + '/' };
        }
        request.uri += '/index.html';
    }

    return request;
}
