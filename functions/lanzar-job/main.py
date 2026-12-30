import os
from datetime import date, datetime
from zoneinfo import ZoneInfo

import functions_framework
from google.cloud import run_v2

JOB_NAME = os.environ["JOB_NAME"]  # projects/<p>/locations/<r>/jobs/<n>
TIMEZONE = ZoneInfo(os.environ.get("TIMEZONE", "Europe/Madrid"))

client = run_v2.JobsClient()


@functions_framework.http
def lanzar_job(request):
    """Lanza el Cloud Run Job pasándole FECHA_PROCESO.

    Sin cuerpo usa la fecha de hoy (zona TIMEZONE). Para reprocesar otro día:
    POST {"fecha": "YYYY-MM-DD"}.

    Un cuerpo que no se entienda se rechaza: caer a la fecha de hoy lanzaría el
    job con una fecha distinta de la pedida.
    """
    if request.get_data():
        # force: Cloud Scheduler envía application/octet-stream si no se indica
        # Content-Type, y sin force el JSON se ignoraría.
        body = request.get_json(force=True, silent=True)
        if not isinstance(body, dict) or set(body) != {"fecha"}:
            return {"error": 'cuerpo no válido: se espera {"fecha": "YYYY-MM-DD"} o vacío'}, 400
        fecha = body["fecha"]
    else:
        fecha = datetime.now(TIMEZONE).date().isoformat()

    try:
        fecha = date.fromisoformat(fecha).isoformat()
    except (TypeError, ValueError):
        return {"error": f"fecha '{fecha}' no tiene formato YYYY-MM-DD"}, 400

    overrides = run_v2.RunJobRequest.Overrides(
        container_overrides=[
            run_v2.RunJobRequest.Overrides.ContainerOverride(
                env=[run_v2.EnvVar(name="FECHA_PROCESO", value=fecha)]
            )
        ]
    )
    # No se espera a que termine el job: solo se confirma que se ha lanzado.
    operation = client.run_job(request=run_v2.RunJobRequest(name=JOB_NAME, overrides=overrides))
    print(f"Job lanzado con FECHA_PROCESO={fecha}: {operation.operation.name}")
    return {"fecha_proceso": fecha, "operation": operation.operation.name}, 200
