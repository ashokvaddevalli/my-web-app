# My Python Flask Web Application

A beginner-friendly Flask application prepared for Docker, GitHub Actions, Docker Hub, and manual deployment to AWS ECS Fargate.

## Run locally with Python

```bash
python -m venv venv
```

Windows Git Bash:
```bash
source venv/Scripts/activate
```

Install dependencies:
```bash
python -m pip install -r requirements.txt
```

Start the app:
```bash
python app.py
```

Open:
- http://127.0.0.1:5000
- http://127.0.0.1:5000/health

## Build and run with Docker

```bash
docker build -t my-web-app:v1 .
docker run --rm -p 5000:5000 my-web-app:v1
```

Open http://localhost:5000.

## GitHub Actions and Docker Hub

1. Create a **public** Docker Hub repository named `my-web-app`.
2. In your GitHub repository, open **Settings → Secrets and variables → Actions**.
3. Add these repository secrets:
   - `DOCKERHUB_USERNAME`: your Docker Hub username
   - `DOCKERHUB_TOKEN`: a Docker Hub access token with Read & Write permissions
4. Push a commit to the `main` branch. The workflow builds the image and pushes both the commit-SHA tag and `latest` to Docker Hub.

The workflow only builds and pushes the image. It does **not** deploy to ECS; ECS deployment remains manual.

## Push this project to GitHub

Create an empty GitHub repository, then run these commands from this folder:

```bash
git init
git add .
git commit -m "Initial Flask application"
git branch -M main
git remote add origin https://github.com/YOUR_USERNAME/my-web-app.git
git push -u origin main
```

Replace `YOUR_USERNAME` with your GitHub username.
