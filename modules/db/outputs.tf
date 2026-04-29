output "credentials" {
  value = {
    psql_conninfo = "host=${local.hostname} port=5432 dbname=${nonsensitive(data.kubernetes_secret_v1.creds.data["dbname"])} user=${nonsensitive(data.kubernetes_secret_v1.creds.data["user"])} password=${nonsensitive(data.kubernetes_secret_v1.creds.data["password"])} sslmode=require sslnegotiation=direct"
    jdbc          = "jdbc:postgresql://${local.hostname}:5432/${urlencode(nonsensitive(data.kubernetes_secret_v1.creds.data["dbname"]))}?user=${urlencode(nonsensitive(data.kubernetes_secret_v1.creds.data["user"]))}&password=${urlencode(nonsensitive(data.kubernetes_secret_v1.creds.data["password"]))}&sslmode=require&sslNegotiation=direct"
  }
}
