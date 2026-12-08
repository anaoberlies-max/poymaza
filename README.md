# POYMAΣA · Rótulo Cocriado

App da campanha em que a comunidade desenha o rótulo da edição limitada do iogurte grego POYMAΣA.

- **Participar:** envio da ilustração com pré-visualização ao vivo no pote (uma proposta por pessoa)
- **Galeria:** todas as propostas, com pesquisa e QR de cada uma
- **Votar:** o QR abre a proposta; um voto por pessoa, que pode mudar durante a votação
- **Resultados:** propostas, votos, metas e classificação

É um site estático (HTML, CSS e JavaScript) que usa o [Supabase](https://supabase.com) para o login por email, a base de dados e as imagens. Corre no GitHub Pages sem servidor próprio.

## Ficheiros

| Ficheiro | Para quê |
|---|---|
| `index.html` | A app |
| `logo.png` | Logótipo POYMAΣA |
| `config.js` | Endereço e chave pública do Supabase |
| `supabase/schema.sql` | Tabelas, regras de acesso e armazenamento das imagens |

## Instalação (cerca de 15 minutos)

### 1. Criar o projeto no Supabase
1. Cria uma conta em supabase.com e um projeto novo (região: Europa, por exemplo Frankfurt).
2. Abre **SQL Editor → New query**, cola o conteúdo de `supabase/schema.sql` e carrega em **Run**.

### 2. Ligar a app ao Supabase
1. Em **Project Settings → API**, copia o **Project URL** e a **anon public key**.
2. Cola os dois em `config.js`.
3. Nunca ponhas a `service_role key` no repositório.

### 3. Publicar no GitHub Pages
1. Envia esta pasta para um repositório no GitHub.
2. Em **Settings → Pages**, escolhe **Deploy from a branch**, ramo `main`, pasta `/ (root)`.
3. O endereço fica algo como `https://<utilizador>.github.io/<repositorio>/`.

### 4. Autorizar o login nesse endereço
No Supabase, em **Authentication → URL Configuration**:
- **Site URL:** o endereço do GitHub Pages
- **Redirect URLs:** o mesmo endereço

### 5. Email para a campanha real (importante)
O email incluído no Supabase só envia poucas mensagens por hora e serve apenas para testes. Antes do lançamento, configura um serviço de email próprio (por exemplo Brevo, Resend ou Amazon SES) em **Authentication → Emails → SMTP Settings**. Ajusta também o texto do email de login para português.

## Gerir a campanha

Faz-se no Supabase, em **SQL Editor** ou **Table Editor**.

```sql
-- Mudar de fase: 'propostas' (abr.–mai.), 'votacao' (jun.), 'edicao' (set.–out.)
update settings set phase = 'votacao' where id = 1;

-- Esconder uma proposta imprópria (pelo código mostrado na galeria)
update proposals set status = 'rejeitada' where code = 'ABCDE';

-- Ver a classificação
select p.code, p.title, p.author, coalesce(c.votes, 0) as votos
from proposals p left join vote_counts() c on c.proposal_id = p.id
where p.status <> 'rejeitada' order by votos desc;

-- Declarar a vencedora
update settings set winner = (select id from proposals where code = 'ABCDE') where id = 1;
```

## Regras que o Supabase garante

- Uma proposta e um voto por conta de email.
- As propostas só se podem enviar ou editar na fase `propostas`, e os votos só na fase `votacao`.
- Ninguém do público consegue mudar o estado de uma proposta, a fase ou a vencedora.
- A contagem de votos é pública, mas quem votou em quê não é.
- As imagens aceites são PNG, JPG ou WebP, até 10 MB, e cada pessoa só envia para a sua própria pasta.

## Antes do lançamento

- Escrever o regulamento e a política de privacidade (RGPD) e pô-los em ligação no formulário.
- Configurar o email próprio (passo 5).
- Combater votos falsos: um email por voto ajuda, mas para 80.000 votos convém juntar CAPTCHA (o Supabase suporta hCaptcha e Turnstile) e vigiar os domínios de email descartáveis.
- Testar no telemóvel o percurso completo: ler o QR, receber o email, votar.
