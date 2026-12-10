function handler(event) {
    var request = event.request;
    var parameters = [];

    for (var key in request.querystring) {
        var parameter = request.querystring[key];
        var values = parameter.multiValue || [parameter];
        for (var i = 0; i < values.length; i++) {
            parameters.push(key + '=' + values[i].value);
        }
    }

    var query = parameters.length ? '?' + parameters.join('&') : '';
    return {
        statusCode: 301,
        statusDescription: 'Moved Permanently',
        headers: { location: { value: 'https://gilbertworks.co' + request.uri + query } },
    };
}
