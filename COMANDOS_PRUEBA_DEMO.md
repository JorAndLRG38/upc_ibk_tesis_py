# Comandos de prueba de la demo

1. Conexión a SQL Server: `& .\.venv\Scripts\python.exe -m scripts.check_db_connection --json`
2. Cliente 1 por DNI (califica): `& .\.venv\Scripts\python.exe -m scripts.report_credit_demo --tipo DNI --documento 99000001`
3. Cliente 2 por RUC (califica): `& .\.venv\Scripts\python.exe -m scripts.report_credit_demo --tipo RUC --documento 10990000020`
4. Cliente 3 por DNI (no califica): `& .\.venv\Scripts\python.exe -m scripts.report_credit_demo --tipo DNI --documento 99000003`
5. Cliente 6 (información financiera pendiente): `& .\.venv\Scripts\python.exe -m scripts.report_credit_demo --tipo DNI --documento 99000006`
6. Cliente 7, solicitud 107: `& .\.venv\Scripts\python.exe -m scripts.report_credit_demo --tipo DNI --documento 99000007 --solicitud 107`
7. Pruebas automatizadas del reporte: `& .\.venv\Scripts\python.exe -m pytest test/test_report_credit_demo.py -q -p no:cacheprovider`
