function handler(event) {
    var response = event.response;
    var directory = event.request.headers['x-site-directory-redirect'];

    if (!directory || response.statusCode < 200 || response.statusCode >= 300) {
        return response;
    }

    var path = directory.value;
    var uri = event.request.uri;
    // Redirect only to this request's directory on the same site.
    if (!/^\/[^/\\]/.test(path) || /[\r\n\\]/.test(path) ||
        (uri !== path + 'index.html' && (uri.endsWith('/') || path !== uri + '/'))) {
        return response;
    }

    return {
        statusCode: 302,
        statusDescription: 'Found',
        headers: { location: { value: path } },
        body: { encoding: 'text', data: '' },
    };
}
