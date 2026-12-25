package br.com.podio.podio

import android.app.job.JobInfo
import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.app.job.JobService
import android.content.ComponentName
import android.content.Context
import org.json.JSONArray
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import kotlin.concurrent.thread

/**
 * Envia as marcações guardadas sem internet quando a conexão volta, mesmo com o
 * app fechado. A fila é do Dart; aqui só anotamos o que já foi enviado. Se os
 * dois enviarem a mesma marcação, a API não conta duas vezes.
 */
class EnvioService : JobService() {
    override fun onStartJob(params: JobParameters): Boolean {
        thread {
            val terminou = try { enviar() } catch (e: Exception) { false }
            jobFinished(params, !terminou)
        }
        return true
    }

    override fun onStopJob(params: JobParameters) = true

    private fun enviar(): Boolean {
        val dados = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val chave = dados.getString("flutter.chave", null) ?: return true
        val api = dados.getString("flutter.api", null) ?: return true
        val fila = JSONArray(dados.getString("flutter.fila", "[]"))
        for (i in 0 until fila.length()) {
            val m = fila.getJSONObject(i)
            val id = m.getString("id")
            if (id in enviadas(this)) continue
            when (val status = postar("$api/dias", chave, m)) {
                200, 400, 403, 409 -> anotar(this, id)
                401 -> return true // precisa entrar de novo; o app cuida disso
                else -> { android.util.Log.w("Podio", "envio: $status"); return false }
            }
        }
        return true
    }

    private fun postar(endereco: String, chave: String, m: JSONObject): Int {
        val corpo = JSONObject()
        for (k in listOf("pessoa", "data", "tipo", "corrigir", "marcado_em")) corpo.put(k, m.opt(k) ?: JSONObject.NULL)
        corpo.put("atrasada", true)
        val c = URL(endereco).openConnection() as HttpURLConnection
        try {
            c.requestMethod = "POST"
            c.connectTimeout = 15000
            c.readTimeout = 15000
            c.doOutput = true
            c.setRequestProperty("content-type", "application/json")
            c.setRequestProperty("authorization", "Bearer $chave")
            c.outputStream.use { it.write(corpo.toString().toByteArray()) }
            return c.responseCode
        } finally {
            c.disconnect()
        }
    }

    companion object {
        private const val TRABALHO = 1
        private fun notas(c: Context) = c.getSharedPreferences("podio_envio", Context.MODE_PRIVATE)
        private fun enviadas(c: Context): Set<String> = notas(c).getStringSet("ids", null) ?: emptySet()
        private fun anotar(c: Context, id: String) {
            notas(c).edit().putStringSet("ids", enviadas(c) + id).commit()
        }

        fun retirarEnviadas(c: Context): List<String> {
            val ids = enviadas(c).toList()
            if (ids.isNotEmpty()) notas(c).edit().clear().commit()
            return ids
        }

        fun agendar(c: Context) {
            val j = JobInfo.Builder(TRABALHO, ComponentName(c, EnvioService::class.java))
                .setRequiredNetworkType(JobInfo.NETWORK_TYPE_ANY)
                .setPersisted(true)
                .build()
            c.getSystemService(JobScheduler::class.java).schedule(j)
        }
    }
}
