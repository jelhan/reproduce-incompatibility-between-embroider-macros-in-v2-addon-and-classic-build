// Identical in every app under apps/. The app sets
//   '@embroider/macros': { setConfig: { 'repro-addon': { flavor: 'from-app', enabled: true } } }
// and the v2 addon's <MacroProbe /> reads that config via JS and template macros.
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render } from '@ember/test-helpers';
import MacroProbe from 'repro-addon/components/macro-probe';

module('Integration | repro-addon | <MacroProbe />', function (hooks) {
  setupRenderingTest(hooks);

  test('JS macro getOwnConfig() sees the app config (control)', async function (assert) {
    await render(<template><MacroProbe /></template>);
    assert.dom('[data-test-js-config]').hasText('from-app');
  });

  test('template macro {{macroGetOwnConfig}} sees the app config', async function (assert) {
    await render(<template><MacroProbe /></template>);
    assert.dom('[data-test-hbs-config]').hasText('from-app');
  });

  test('template macro {{macroCondition}} is evaluated with the app config', async function (assert) {
    await render(<template><MacroProbe /></template>);
    assert.dom('[data-test-hbs-condition]').hasText('enabled');
  });
});
