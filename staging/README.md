1. GitLab project & runner

Push this repo to a GitLab project (the one containing .gitlab-ci.yml).
Install gitlab-runner directly on your deploy server, register it with the Docker executor, and give it the tag deploy-server (matches tags: [deploy-server] in the staging/production jobs).
In the runner's config.toml, mount the host's Docker socket and enable privileged mode for the build job's docker:26-dind service:

2. Server prerequisites

Docker Engine + compose plugin installed on the server; deploy user in the docker group.
Create /opt/frappe-production/ with a hand-created .env (from example.env) containing DB_PASSWORD, LETSENCRYPT_EMAIL, SITES_RULE, MIGRATE_SITES=true — never committed to git.
/opt/frappe-staging/workspace/ will be created automatically by bootstrap-staging.sh.
3. GitLab CI/CD variables (Settings → CI/CD → Variables, on this project)

CUSTOM_APP_HOST, CUSTOM_APP_PATH, CUSTOM_APP_BRANCH, CUSTOM_APP_TOKEN — private app repo location + deploy token, used by render-apps-json.sh to render apps.json.
No SSH/registry secrets needed — the runner lives on the server, and CI_REGISTRY*/CI_JOB_TOKEN are predefined by GitLab.
4. Fix the two placeholders in .gitlab-ci.yml

deploy-staging's CUSTOM_APP_DIR_NAME: your_custom_app → your app's actual folder name under frappe-bench/apps/.
The staging.example.com / example.com URLs → your real domains.
5. One-time bootstrap

Run the bootstrap-staging job manually (GitLab → CI/CD → Pipelines → run the manual job) — it brings up docker-compose.yml and initializes bench + site + apps via installer.py.
After the first successful deploy-production (see step 6), manually run docker compose exec backend bench new-site <site> --db-root-password ... --install-app erpnext once on the production stack.
6. Push and deploy

Push to main → build-image builds & pushes the custom image (production path) and deploy-staging auto-runs (staging path, no image involved).
Click deploy-production manually when ready to ship to production.
7. Optional: wire up the separate custom-app repo

Add a trigger-deploy job in that repo's own .gitlab-ci.yml (shown earlier) so pushes there automatically trigger this pipeline, passing CUSTOM_APP_BRANCH/CUSTOM_APP_SHA.
Known caveats to keep in mind

Staging's git-fetch reuses the token baked into the container's git remote at bootstrap time — re-run bootstrap-staging if CUSTOM_APP_TOKEN rotates.
staging.localhost needs a hosts/DNS entry pointing at the server if you want to browse it by that hostname on port 8000.


Custom app trigger-deploy: .gitlab-ci.yml
trigger-deploy:
  stage: deploy
  trigger:
    project: your-group/frappe_docker
    branch: main
  variables:
    CUSTOM_APP_BRANCH: $CI_COMMIT_REF_NAME
    CUSTOM_APP_SHA: $CI_COMMIT_SHORT_SHA