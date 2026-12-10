'use strict';

const EmberApp = require('ember-cli/lib/broccoli/ember-app');

module.exports = function (defaults) {
  const app = new EmberApp(defaults, {
    '@embroider/macros': {
      // The app configures the v2 addon. The addon's component reads this
      // both from JS (getOwnConfig) and from its template (macroGetOwnConfig).
      setConfig: {
        'repro-addon': { flavor: 'from-app', enabled: true },
      },
    },
  });

  return app.toTree();
};
