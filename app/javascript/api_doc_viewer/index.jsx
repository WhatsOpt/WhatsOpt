import React from 'react';
import PropTypes from 'prop-types';
import SwaggerUI from 'swagger-ui-react';
import 'swagger-ui-react/swagger-ui.css';

function SwaggerApiDoc({ api }) {
  // "Try it out" requests are authenticated by the session cookie (same origin):
  // only the CSRF token has to be added
  function requestInterceptor(req) {
    req.headers['X-CSRF-Token'] = api.csrfToken;
    return req;
  }

  return <SwaggerUI url={api.docUrl()} requestInterceptor={requestInterceptor} docExpansion="list" />;
}

SwaggerApiDoc.propTypes = {
  api: PropTypes.object.isRequired,
};

export default SwaggerApiDoc;
