const assert = require('node:assert/strict');
const { readFileSync } = require('node:fs');
const { join } = require('node:path');
const { test } = require('node:test');
const { runInNewContext } = require('node:vm');

function loadFunction(name) {
    return runInNewContext(readFileSync(join(__dirname, name + '.js'), 'utf8') + '\nhandler;');
}

const directoryRequest = loadFunction('directory-request');
const directoryResponse = loadFunction('directory-response');
const gilbertworksRedirect = loadFunction('gilbertworks-redirect');
const marker = 'x-site-directory-redirect';

function request(uri, headers = {}, querystring = {}) {
    return { method: 'GET', uri, headers, querystring };
}

test('root and directory URLs resolve to index.html', () => {
    for (const uri of ['/', '/about/', '/blog/', '/blog/2015/12/15/imagr-0.0.5/']) {
        const result = directoryRequest({ request: request(uri) });
        assert.equal(result.uri, uri + 'index.html');
        assert.equal(result.headers[marker], undefined);
    }
});

test('only a successful directory response redirects to the trailing slash', () => {
    for (const uri of ['/blog', '/blog/2015/12/15/imagr-0.0.5', '/tags/10.7']) {
        const rewritten = directoryRequest({ request: request(uri) });
        assert.equal(rewritten.uri, uri + '/index.html');
        const redirect = directoryResponse({ request: rewritten, response: { statusCode: 200 } });
        assert.equal(redirect.statusCode, 302);
        assert.equal(redirect.headers.location.value, uri + '/');
        for (const statusCode of [403, 404, 500]) {
            const response = { statusCode };
            assert.equal(directoryResponse({ request: rewritten, response }), response);
        }
    }
});

test('published assets and well-known paths are passed through unchanged', () => {
    for (const uri of ['/index.html', '/index.xml', '/photo.png', '/downloads/profile.mobileconfig', '/tools/icon.gifbrew', '/.well-known/acme-challenge/token']) {
        const result = directoryRequest({ request: request(uri, { [marker]: { value: '//example.com/' } }) });
        assert.equal(result.uri, uri);
        assert.equal(result.headers[marker], undefined);
    }
});

test('directory redirects reject forged destinations', () => {
    for (const value of ['//example.com/', '/\\example.com/', '/another-directory/', '/about/\r\nInjected: value']) {
        const response = { statusCode: 200 };
        assert.equal(directoryResponse({ request: request('/about', { [marker]: { value } }), response }), response);
    }
});

test('Gilbertworks redirects encoded paths and preserves repeated query values', () => {
    const response = gilbertworksRedirect({ request: request('/some%20path', {}, {
        x: { value: 'a%2Bb', multiValue: [{ value: 'a%2Bb' }, { value: 'three' }] },
        z: { value: 'two' },
        empty: { value: '' },
    }) });
    assert.equal(response.statusCode, 301);
    assert.equal(response.headers.location.value, 'https://gilbertworks.co/some%20path?x=a%2Bb&x=three&z=two&empty=');
});
