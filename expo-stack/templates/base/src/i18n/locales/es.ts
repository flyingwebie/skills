import type { Translations } from './en'

// Annotated with Translations so a missing or misspelled key is a compile error
// rather than a string that silently falls back at runtime.
export const es: Translations = {
  common: {
    cancel: 'Cancelar',
    save: 'Guardar',
    retry: 'Reintentar',
    continue: 'Continuar',
    skip: 'Omitir',
    done: 'Listo',
  },
  auth: {
    signIn: 'Iniciar sesión',
    signUp: 'Crear cuenta',
    email: 'Correo electrónico',
    password: 'Contraseña',
    signOut: 'Cerrar sesión',
    noAccount: '¿Aún no tienes cuenta?',
    haveAccount: '¿Ya tienes una cuenta?',
  },
  onboarding: {
    welcomeTitle: 'Bienvenido',
    welcomeBody: 'Una frase breve y honesta sobre lo que esta app hace por ti.',
    getStarted: 'Empezar',
  },
  home: {
    title: 'Inicio',
    empty: 'Aquí no hay nada todavía',
    emptyBody: 'Lo que crees aparecerá aquí.',
    error: 'No se pudieron cargar tus elementos.',
  },
  settings: {
    title: 'Ajustes',
    language: 'Idioma',
    system: 'Usar idioma del dispositivo',
    appearance: 'Apariencia',
    themeLight: 'Claro',
    themeDark: 'Oscuro',
    themeSystem: 'Sistema',
  },
}
