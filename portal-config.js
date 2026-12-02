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

  // Planilha editada pela equipe (aba gid=250277242).
  // Usada pelo botão "Importar a planilha atual do Google" no painel e como
  // reserva do portal caso o Supabase fique indisponível ou vazio.
  fallbackCsvUrl:
    "https://docs.google.com/spreadsheets/d/1gJ5VIcQ9zn_uYSXDM0Z1uE41AOCLhYaH-xZyBOe7Soc/gviz/tq?tqx=out:csv&gid=250277242"
};
