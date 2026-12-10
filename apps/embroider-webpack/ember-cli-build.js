'use strict';

const EmberApp = require('ember-cli/lib/broccoli/ember-app');
const { maybeEmbroider } = require('@embroider/test-setup');

module.exports = function (defaults) {
  const app = new EmberApp(defaults, {
    '@embroider/macros': {
      setConfig: {
        'repro-addon': { flavor: 'from-app', enabled: true },
      },
    },
  });

  // Builds with Embroider 3 + webpack when USE_EMBROIDER=true (set by the
  // `test` script), otherwise falls back to the classic pipeline.
  return maybeEmbroider(app);
};
