# Guia de Execução e Deploy — PontoApp (Inttense)

Arquitetura 100% livre de créditos Base44:
- **Backend (`backend/`):** Node.js + TypeScript + Express + `@vladmandic/face-api` (WASM/CPU self-hosted) + Cloud Firestore.
- **Frontend (`portal_controle_ponto/`):** Flutter Web (Firebase Hosting) + Android APK.

---

## 1. Rodar Localmente (Desenvolvimento)

### Backend (com banco local `backend/data/local_db.json`)
```bash
cd backend
npm install
npm run seed
npm run dev
```
O servidor inicia em `http://localhost:8080` com os 12 funcionários, 2 horários e 500 registros migrados da Inttense.
- Admin: usuário `admin` / senha `2349`
- Funcionários migrados: senha inicial `1234` (solicite que recadastrem o rosto na aba **Funcionários > Editar > Reconhecimento Facial**).

### Flutter Web / Android
```bash
cd portal_controle_ponto
flutter pub get
flutter run -d chrome
# Para emulador Android (aponta automaticamente para http://10.0.2.2:8080):
flutter run
```

---

## 2. Deploy do Backend no Google Cloud Run + Seed no Firestore

1. Autentique no projeto GCP/Firebase e habilite Cloud Run + Cloud Build + Firestore:
```bash
gcloud config set project SEU_PROJETO_ID
gcloud services enable run.googleapis.com cloudbuild.googleapis.com firestore.googleapis.com
```

2. Faça o deploy do backend no Cloud Run (região `southamerica-east1`):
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

3. Importe os dados migrados da Inttense no Cloud Firestore (execute uma única vez da sua máquina com uma Service Account ou Application Default Credentials):
```bash
gcloud auth application-default login
cd backend
DATA_STORE=firestore npm run seed
```

---

## 3. Deploy do Frontend Flutter Web no Firebase Hosting

Como o `firebase.json` já reescreve `/api/**` para o serviço `ponto-api` no Cloud Run (`southamerica-east1`), o build Web usa rotas relativas automaticamente:
```bash
cd portal_controle_ponto
flutter build web --release

cd ..
firebase use SEU_PROJETO_ID
firebase deploy --only hosting
```

---

## 4. Build do APK Android (Produção)

Substitua `https://SEU_DOMINIO.web.app` pela URL do Firebase Hosting (ou URL direta do Cloud Run):
```bash
cd portal_controle_ponto
flutter build apk --release --dart-define=API_BASE_URL=https://SEU_DOMINIO.web.app
```
O APK estará em `portal_controle_ponto/build/app/outputs/flutter-apk/app-release.apk`.
