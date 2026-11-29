import React from 'react';
import { createRoot } from 'react-dom/client';

import SwaggerApiDoc from 'api_doc_viewer';
import WhatsOptApi from '../utils/WhatsOptApi';

document.addEventListener('DOMContentLoaded', () => {
  const csrfToken = document.getElementsByName('csrf-token')[0].getAttribute('content');
  const relativeUrlRoot = document
    .getElementsByName('relative-url-root')[0]
    .getAttribute('content');

  const runnerElt = document.getElementById('apidoc');

  const api = new WhatsOptApi(csrfToken, relativeUrlRoot);

  const root = createRoot(runnerElt);
  root.render(<SwaggerApiDoc api={api} />);
});
