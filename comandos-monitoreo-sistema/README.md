# Auditoría de accesos y usuarios en GNU/Linux

El objetivo de este encuentro es explorar diez comandos que permiten obtener información sobre los accesos a un servidor GNU/Linux, identificar sesiones activas, analizar intentos de autenticación y reconocer usuarios con privilegios administrativos.

## Comandos de auditoría

### 1. Identificación de usuarios conectados

```bash
who
```

Consulta las sesiones de usuario registradas actualmente en el sistema. Permite identificar el usuario, la terminal, el momento de inicio de sesión y, cuando corresponde, el origen de la conexión.

Otro ejemplo:

```bash
who -a
```

Muestra información adicional sobre sesiones, procesos de inicio de sesión y eventos registrados en `utmp`.

### 2. Actividad de los usuarios conectados

```bash
w -h
```

Muestra los usuarios conectados, el origen de sus conexiones, el tiempo de inactividad y los comandos que están ejecutando. El parámetro `-h` omite el encabezado.

Otro ejemplo:

```bash
w -i
```

Muestra las direcciones IP de las conexiones remotas sin resolver sus nombres de host.

### 3. Historial de inicios de sesión

```bash
last -n 3
```

Consulta los registros históricos almacenados en `/var/log/wtmp` y muestra las últimas tres entradas.

A diferencia de `who`, permite consultar sesiones que ya finalizaron.

Otro ejemplo:

```bash
last -i -s today
```

Muestra las sesiones registradas durante el día actual, utilizando direcciones IP en lugar de nombres de host.

### 4. Identificación de autenticaciones SSH exitosas

```bash
journalctl -u ssh --since today | grep Accepted
```

Consulta los registros del servicio SSH desde el comienzo del día y filtra las autenticaciones aceptadas.

Permite identificar el usuario, la dirección IP de origen y el método de autenticación utilizado.

Otro ejemplo:

```bash
journalctl -u ssh --since "24 hours ago" | grep 'Accepted publickey'
```

Identifica las autenticaciones mediante clave pública durante las últimas 24 horas.

### 5. Conteo de intentos fallidos de autenticación

```bash
journalctl -u ssh --since today | grep -c 'Failed password'
```

Cuenta los registros correspondientes a intentos fallidos de autenticación mediante contraseña durante el día actual.

El parámetro `-c` de `grep` devuelve la cantidad de líneas coincidentes en lugar de su contenido.

Otro ejemplo:

```bash
journalctl -u ssh --since "1 hour ago" | grep -c 'Invalid user'
```

Cuenta los registros de intentos de acceso con nombres de usuarios inexistentes o no válidos durante la última hora.

### 6. Identificación de direcciones IP con mayor cantidad de intentos fallidos

```bash
sudo journalctl -u ssh --since today \
| grep 'Failed password' \
| awk '{print $(NF-3)}' | sort | uniq -c \
| sort -rn | head -3
```

Procesa los registros de autenticación para identificar las tres direcciones IP con mayor cantidad de intentos fallidos.

- `awk` extrae la dirección IP según la posición del campo en el registro.
- `sort` ordena las direcciones IP.
- `uniq -c` contabiliza las repeticiones.
- `sort -rn` ordena los resultados numéricamente de mayor a menor.
- `head -3` limita la salida a tres resultados.

Otro ejemplo:

```bash
sudo journalctl -u ssh --since today \
| grep 'Failed password' \
| grep -oP 'from \K\S+' \
| sort | uniq -c | sort -rn
```

Extrae las direcciones IP tomando como referencia la palabra `from`, sin depender de la posición absoluta de los campos.

### 7. Auditoría de comandos ejecutados mediante sudo

```bash
journalctl _COMM=sudo --since today | grep COMMAND
```

Consulta los registros asociados al proceso `sudo` para identificar los comandos registrados durante el día.

Permite obtener información sobre el usuario que solicitó la ejecución, la terminal, el directorio de trabajo y el comando ejecutado.

Otro ejemplo:

```bash
journalctl _COMM=sudo --since today | grep 'USER=root'
```

Filtra las operaciones registradas cuyo usuario de destino es `root`.

El comando original tenía un error de sintaxis. `_COMM=sudo` es un filtro sobre un campo del journal y no requiere el parámetro `-u`.

### 8. Identificación de usuarios pertenecientes al grupo sudo

```bash
getent group sudo
```

Consulta la base de datos de grupos del sistema y muestra los miembros registrados explícitamente en el grupo `sudo`.

En distribuciones como Debian y Ubuntu, este grupo normalmente concede privilegios administrativos mediante `sudo`, aunque no constituye la única forma de otorgarlos.

Otro ejemplo:

```bash
getent group adm
```

Identifica los miembros explícitos del grupo `adm`, normalmente asociado al acceso a registros del sistema.

### 9. Identificación de usuarios con shells habilitadas

```bash
grep -vE 'nologin|false' /etc/passwd | cut -d: -f1
```

Excluye las entradas que contienen `nologin` o `false` y extrae los nombres de usuario restantes.

Permite obtener una aproximación a las cuentas locales que disponen de una shell potencialmente utilizable.

Esto no implica necesariamente que dichas cuentas tengan permitido autenticarse.

Otro ejemplo:

```bash
grep -E '/bin/bash$' /etc/passwd
```

Identifica las cuentas locales que tienen Bash configurado como shell.

### 10. Auditoría de claves SSH autorizadas

```bash
awk '{print $NF}' ~/.ssh/authorized_keys
```

Extrae el último campo de cada línea del archivo de claves públicas autorizadas del usuario actual.

Habitualmente, ese campo corresponde al comentario utilizado para identificar la clave, aunque puede no existir o contener varias palabras.

Otro ejemplo:

```bash
ssh-keygen -lf ~/.ssh/authorized_keys
```

Muestra las huellas digitales, el tamaño y el tipo de las claves públicas autorizadas, permitiendo identificarlas independientemente de sus comentarios.

## Generación y visualización del reporte

Ejecutar script:

```bash
sudo bash report.sh
```

Levantar app para visualizar el reporte:

```bash
docker run --rm --name nginx-report -p 8080:80 -v "$PWD":/usr/share/nginx/html:ro nginx:alpine
```

Acceder:

```text
http://IPSERVIDOR:8080/report.html
```

