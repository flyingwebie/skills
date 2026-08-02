/**
 * Shared components, consumed AS SOURCE — no build step, no stale dist, and
 * Tailwind can see the class names.
 *
 * That last part only works if the app's global.css has an @source directive
 * pointing here. Tailwind scans from the CSS entry file's directory, so without
 * it these components render completely unstyled with no error:
 *
 *   @source '../../../packages/ui/src';
 */
export { Badge } from './badge'
