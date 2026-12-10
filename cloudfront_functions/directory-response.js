function handler(event) {
    var response = event.response;
    var directory = event.request.headers['x-site-directory-redirect'];

    if (!directory || response.statusCode < 200 || response.statusCode >= 300) {
        return response;
    }

    return {
        statusCode: 302,
        statusDescription: 'Found',
        headers: { location: { value: directory.value } },
        body: { encoding: 'text', data: '' },
    };
}
