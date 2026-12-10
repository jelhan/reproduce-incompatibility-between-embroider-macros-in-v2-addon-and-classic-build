import { getOwnConfig } from '@embroider/macros';

// JS macro: evaluated by @embroider/macros' babel plugin. Works in every
// consumer, including classic ember-cli + ember-auto-import.
const jsFlavor = getOwnConfig()?.flavor;

// Template macros: evaluated by @embroider/macros' *template* AST transforms.
// These are what ember-auto-import 2.x does not apply to v2 addons.
<template>
  <span data-test-js-config>{{jsFlavor}}</span>
  <span data-test-hbs-config>{{macroGetOwnConfig "flavor"}}</span>
  {{#if (macroCondition (macroGetOwnConfig "enabled"))}}
    <span data-test-hbs-condition>enabled</span>
  {{else}}
    <span data-test-hbs-condition>disabled</span>
  {{/if}}
</template>
