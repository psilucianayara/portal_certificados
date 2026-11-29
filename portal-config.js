/*
 * Configuração do Portal de Certificados.
 *
 * Projeto Supabase: portal_certificados (us-east-1)
 * A chave abaixo é a "publishable" (pública por design): só permite ler a base
 * publicada. NUNCA coloque aqui a chave "service_role".
 */
window.PORTAL_CONFIG = {
  supabaseUrl: "https://oupalpqsojtiaazvnwvu.supabase.co",
  supabaseAnonKey: "sb_publishable_4FYRvRutQGXV4ac74LgsIg_4ahs40HE",

  // Reserva: usada apenas se o Supabase estiver indisponível ou vazio.
  // Mantém o portal no ar durante a migração.
  fallbackCsvUrl:
    "https://docs.google.com/spreadsheets/d/e/2PACX-1vT1jbF0BYrh8U8JD0MqLv-yKYbytGonnfwLomMzWlf9LVKycjZEQt62lNfpfBky2l8qXTa96PjmU5iC/pub?output=csv"
};
