# Deploy Homestreet API to Cloud Run

```bash
gcloud run deploy homestreet-api \
  --source backend/ \
  --region us-east1 \
  --allow-unauthenticated \
  --min-instances 1 \
  --set-env-vars AUTH_ALLOW_MOCK=false,APPLE_BUNDLE_ID=com.homelife.homelife \
  --set-secrets JWT_SECRET=JWT_SECRET:latest
```

Set `DATABASE_URL` to Cloud SQL Postgres for production. Mount `uploads/` via Cloud Storage FUSE or switch `media` routes to GCS.

Pilot dashboard: `GET /pilot/dashboard` with header `X-Pilot-Admin: <PILOT_ADMIN_TOKEN>`.