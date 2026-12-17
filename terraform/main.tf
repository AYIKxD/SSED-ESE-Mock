terraform {
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
  }
}

provider "docker" {}

resource "docker_network" "taskflow" {
  name   = "taskflow-terraform-net"
  driver = "bridge"
  labels {
    label = "project"
    value = "taskflow"
  }
}

resource "docker_image" "postgres" {
  name         = "postgres:16-alpine"
  keep_locally = true
}

resource "docker_image" "redis" {
  name         = "redis:7-alpine"
  keep_locally = true
}

resource "docker_image" "frontend" {
  name         = "ssed-frontend:1.0.0"
  keep_locally = true
}

resource "docker_image" "backend" {
  name         = "ssed-backend:1.0.0"
  keep_locally = true
}

resource "docker_container" "postgres" {
  name  = "taskflow-terraform-postgres"
  image = docker_image.postgres.image_id
  env = [
    "POSTGRES_DB=taskflow",
    "POSTGRES_USER=taskflow_user",
    "POSTGRES_PASSWORD=change_this_db_password"
  ]
  networks_advanced {
    name = docker_network.taskflow.name
  }
  labels {
    label = "project"
    value = "taskflow"
  }
  labels {
    label = "tier"
    value = "database"
  }
  volumes {
    host_path      = abspath("${path.module}/../backend/db/init.sql")
    container_path = "/docker-entrypoint-initdb.d/init.sql"
    read_only      = true
  }
}

resource "docker_container" "redis" {
  name  = "taskflow-terraform-redis"
  image = docker_image.redis.image_id
  networks_advanced {
    name = docker_network.taskflow.name
  }
  labels {
    label = "project"
    value = "taskflow"
  }
  labels {
    label = "tier"
    value = "cache"
  }
}

resource "docker_container" "backend" {
  name  = "taskflow-terraform-backend"
  image = docker_image.backend.image_id
  env = [
    "PORT=3000",
    "DATABASE_URL=postgresql://taskflow_user:change_this_db_password@taskflow-terraform-postgres:5432/taskflow",
    "REDIS_URL=redis://taskflow-terraform-redis:6379",
    "JWT_SECRET=terraform_development_secret"
  ]
  networks_advanced {
    name    = docker_network.taskflow.name
    aliases = ["backend"]
  }
  labels {
    label = "project"
    value = "taskflow"
  }
  labels {
    label = "tier"
    value = "api"
  }
}

resource "docker_container" "frontend" {
  name  = "taskflow-terraform-frontend"
  image = docker_image.frontend.image_id
  ports {
    internal = 80
    external = 3003
  }
  networks_advanced {
    name = docker_network.taskflow.name
  }
  labels {
    label = "project"
    value = "taskflow"
  }
  labels {
    label = "tier"
    value = "frontend"
  }
}

output "app_port" {
  description = "TaskFlow frontend host port"
  value       = "http://localhost:3003"
}
