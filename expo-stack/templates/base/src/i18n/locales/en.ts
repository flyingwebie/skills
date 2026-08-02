// No `as const` here, deliberately. With it, Translations would carry literal
// string types and every other locale would have to repeat the ENGLISH text to
// typecheck. Widening to `string` keeps what we actually want: a missing or
// misspelled key is a compile error, the values are free.
export const en = {
  common: {
    cancel: 'Cancel',
    save: 'Save',
    retry: 'Try again',
    continue: 'Continue',
    skip: 'Skip',
    done: 'Done',
  },
  auth: {
    signIn: 'Sign in',
    signUp: 'Create account',
    email: 'Email',
    password: 'Password',
    signOut: 'Sign out',
    noAccount: 'No account yet?',
    haveAccount: 'Already have an account?',
  },
  onboarding: {
    welcomeTitle: 'Welcome',
    welcomeBody: 'A short, honest sentence about what this app does for you.',
    getStarted: 'Get started',
  },
  home: {
    title: 'Home',
    empty: 'Nothing here yet',
    emptyBody: 'Anything you create will show up here.',
    error: 'Could not load your items.',
  },
  settings: {
    title: 'Settings',
    language: 'Language',
    system: 'Use device language',
    appearance: 'Appearance',
    themeLight: 'Light',
    themeDark: 'Dark',
    themeSystem: 'System',
  },
}

export type Translations = typeof en
