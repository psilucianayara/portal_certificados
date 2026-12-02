# Portal de Certificados · UNINTA Tianguá

Site estático (Vercel) + Supabase como backend. O visitante consulta a base publicada; a equipe publica pela área administrativa, sem tocar em planilha do Google.

## Como funciona

| Peça | Papel |
| --- | --- |
| `index.html` | Portal público: lê a versão **ativa** no Supabase (com a planilha do Google como reserva). |
| `admin.html` (`/admin`) | Painel: login, upload de PDFs, upload/importação da planilha, prévia e publicação. |
| `portal-config.js` | URL e chave pública (`anon`) do projeto Supabase. |
| `supabase/schema.sql` | Tabelas, permissões (RLS), função de publicação e bucket de PDFs. |
| `sw.js` | Service worker (PWA). HTML sempre vem da rede; o admin nunca é cacheado. |

Modelo de dados: cada publicação cria uma **versão** em `versoes` com os certificados em `certificados`. Só uma versão fica `ativa`. O portal público lê a visão `certificados_publicos`, que expõe apenas a versão ativa. Reativar uma versão antiga é um clique.

## Configuração (já feita neste projeto)

O portal já está ligado ao projeto Supabase `oupalpqsojtiaazvnwvu` (`https://oupalpqsojtiaazvnwvu.supabase.co`), com o esquema aplicado e a conta de administração `pesquisaextensaopsicologia@fied.edu.br` criada. Os passos abaixo servem para recriar o ambiente do zero ou montar um segundo portal.

1. **Criar o projeto** em [supabase.com](https://supabase.com) (plano gratuito).
2. **Rodar o esquema:** abra *SQL Editor*, cole todo o conteúdo de `supabase/schema.sql` e execute.
3. **Criar a conta de administração:** em *Authentication › Users › Add user*, informe o e-mail e uma senha (marque "Auto Confirm User").
   - O e-mail precisa estar na tabela `admins` (o esquema já inclui `pesquisaextensaopsicologia@fied.edu.br`; ajuste ou acrescente outros).
4. **Preencher `portal-config.js`** com *Project Settings › API › Project URL* e a chave `anon public`.
5. **Publicar:** commit e push em `main`. A Vercel gera o deploy.

> A chave `anon` é pública por design: com as políticas de RLS do esquema, ela só lê a versão ativa e não escreve nada. Nunca coloque a chave `service_role` no código.

## Uso diário

1. Acesse `https://sistemacertificados.vercel.app/admin` e entre com e-mail e senha.
2. **Envie os PDFs do evento** (caminho principal). Informe programa/evento e semestre uma vez para o lote. Cada PDF gera uma linha por aluno que aparece como autor no documento — todos apontando para o mesmo arquivo. A prévia mostra as linhas, permite corrigir nomes e remover linhas; repetidos (mesmo aluno e trabalho) são descartados.
3. **Publicar** — o lote é **acrescentado** à base atual, e a troca é atômica: se algo falhar, a versão incompleta é descartada e a base anterior continua no ar.

O modo planilha continua disponível em "Publicar por planilha (substitui a base inteira)", para quando a lista vier pronta num .xlsx/.csv. Nesse caso os PDFs já enviados têm prioridade sobre o link da planilha, e a ligação é pelo nome do aluno.

### Colunas reconhecidas na planilha

`nome do aluno` (ou `nome`), `nome do certificado` (ou `evento`), `semestre`, `programa`, `tipo`/`participacao`, `arquivo`/`nome_arquivo_pdf`, `link`/`link_pdf`.

Regras: linha sem nome é ignorada; linha sem link **e** sem PDF correspondente é ignorada e aparece no aviso da prévia. `programa` vazio assume o valor de `evento`; `tipo` vazio assume "Certificado".

## Manutenção

- **Histórico:** ficam as 5 versões mais recentes; as antigas são apagadas automaticamente a cada publicação.
- **PDFs antigos:** os arquivos enviados ao bucket `certificados` não são removidos ao publicar uma nova versão. Se precisar limpar, use *Storage* no painel do Supabase.
- **Nova pessoa na equipe:** adicione o e-mail em *Authentication › Users* e na tabela `admins`.
- **Trocar senha:** *Authentication › Users › ⋯ › Reset password*, ou o próprio usuário pelo link de recuperação.

## Privacidade

A base publica nome completo, evento, semestre e link do documento — dados pessoais sob a LGPD. O portal exige digitar um nome antes de listar resultados e não expõe CPF, matrícula ou e-mail. Evite subir planilhas com colunas extras (o painel ignora colunas desconhecidas, mas elas ficam no arquivo original).
