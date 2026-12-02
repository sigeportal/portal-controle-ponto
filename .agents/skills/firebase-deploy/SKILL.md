---
name: firebase-deploy
description: >-
  Runbook for deploying the PontoApp stack to production: backend Node.js on
  Google Cloud Run, database seed in Cloud Firestore, Flutter Web on Firebase
  Hosting (with /api/** rewrite), and Android APK release builds. Use whenever
  the user asks to deploy, publish, update production, or run a preview channel
  for PontoApp / Inttense.
---

# Deploy PontoApp (Cloud Run + Cloud Firestore + Firebase Hosting)

Este runbook descreve os passos exatos para validar, publicar e verificar o sistema **PontoApp** em produção.

## Pré-requisitos
- `gcloud` CLI autenticado com permissão no projeto GCP/Firebase (`gcloud auth login` e `gcloud config set project <PROJECT_ID>`).
- `firebase` CLI (`npx -y firebase-tools@latest`) autenticado (`firebase login`).
- Flutter SDK e Node.js (>= 20) instalados no computador.
- Arquivos de configuração esperados na raiz do repo:
  - `firebase.json` (Hosting em `portal_controle_ponto/build/web` + rewrite `/api/**` para `serviceId: "ponto-api"` em `southamerica-east1`).
  - `backend/Dockerfile` (porta `8080`, `DATA_STORE=firestore`).

---

## Passo 1: Validação Pré-Deploy (Obrigatória)

Antes de subir para produção, garanta que backend e Flutter passam nos checks locais:

1. **Backend (`backend/`):**
   ```bash
   cd backend
   npm run build
   npm test
   ```
2. **Flutter (`portal_controle_ponto/`):**
   ```bash
   cd portal_controle_ponto
   flutter analyze
   flutter test
   ```

Se algum teste ou análise falhar, corrija antes de prosseguir.

---

## Passo 2: Deploy do Backend no Google Cloud Run

Habilite as APIs (necessário apenas na primeira vez do projeto):
```bash
gcloud services enable run.googleapis.com cloudbuild.googleapis.com firestore.googleapis.com
```

Faça o build e deploy do serviço `ponto-api` na região `southamerica-east1` (exigida pelo `firebase.json`):
```bash
cd backend
gcloud run deploy ponto-api \
  --source . \
  --region southamerica-east1 \
  --allow-unauthenticated \
  --memory 1Gi \
  --cpu 1 \
  --set-env-vars "NODE_ENV=production,DATA_STORE=firestore,APP_TIMEZONE=America/Sao_Paulo,JWT_SECRET=DEFINA_UM_SEGREDO_FORTE_MIN_32_CHARS"
```

> [!IMPORTANT]
> Nunca use o segredo padrão de desenvolvimento em produção. Use ao menos 32 caracteres aleatórios em `JWT_SECRET`, e mantenha `--memory 1Gi` para acomodar os pesos do `@vladmandic/face-api` em WASM.

---

## Passo 3: Seed Inicial no Cloud Firestore (Primeira Implantação)

Para importar os dados migrados da Inttense (`12` funcionários, `2` horários e `500` registros de `backend/data/base44_migration_data.json`) para o Firestore de forma idempotente:

```bash
gcloud auth application-default login
cd backend
DATA_STORE=firestore npm run seed
```

> [!NOTE]
> Só passe `--overwrite` se quiser sobrescrever coleções existentes (`employees`, `work_schedules`, `time_records`, `settings`).

---

## Passo 4: Build e Deploy do Flutter Web no Firebase Hosting

1. Compile o bundle Web de produção (usa rotas relativas `/api/**`, reescritas pelo `firebase.json` para o Cloud Run):
   ```bash
   cd portal_controle_ponto
   flutter build web --release
   ```
2. Para testar em **Preview Channel** antes de publicar em produção:
   ```bash
   cd ..
   npx -y firebase-tools@latest use <PROJECT_ID>
   npx -y firebase-tools@latest hosting:channel:deploy preview-ponto
   ```
3. Para publicar em **Produção** no Firebase Hosting:
   ```bash
   cd ..
   npx -y firebase-tools@latest use <PROJECT_ID>
   npx -y firebase-tools@latest deploy --only hosting
   ```

---

## Passo 5: Build do APK Android (Produção)

Aponte `API_BASE_URL` para a URL do Firebase Hosting (ex.: `https://<PROJECT_ID>.web.app`):
```bash
cd portal_controle_ponto
flutter build apk --release --dart-define=API_BASE_URL=https://<PROJECT_ID>.web.app
```
O APK gerado ficará em `portal_controle_ponto/build/app/outputs/flutter-apk/app-release.apk`.

---

## Passo 6: Verificação Pós-Deploy

Valide que o Firebase Hosting está encaminhando `/api/**` para o Cloud Run, que o Firestore está ativo e o motor facial WASM carregou:

```bash
curl -s https://<PROJECT_ID>.web.app/api/health
```
Resultado esperado: JSON com `"status":"ok"`, `"dataStore":"firestore"` e `"faceEngine":"wasm"`.

Em seguida, valide o login no navegador com o usuário `admin` (senha `2349`) e faça o recadastro facial dos funcionários na aba **Funcionários > Editar > Reconhecimento Facial**.
