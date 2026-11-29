/*
 * Configuração do Portal de Certificados.
 *
 * Preencha supabaseUrl e supabaseAnonKey com os dados do projeto Supabase
 * (Dashboard > Project Settings > API).
 *
 * A chave "anon" é pública por design: ela só permite ler a base publicada.
 * NUNCA coloque aqui a chave "service_role".
 */
window.PORTAL_CONFIG = {
  supabaseUrl: "",
  supabaseAnonKey: "",

  // Reserva: usada apenas se o Supabase estiver indisponível ou vazio.
  // Mantém o portal no ar durante a migração.
  fallbackCsvUrl:
    "https://docs.google.com/spreadsheets/d/e/2PACX-1vT1jbF0BYrh8U8JD0MqLv-yKYbytGonnfwLomMzWlf9LVKycjZEQt62lNfpfBky2l8qXTa96PjmU5iC/pub?output=csv"
};
