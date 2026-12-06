#!/bin/bash

USER_HOME=$(getent passwd "${SUDO_USER:-$USER}" | cut -d: -f6)

jq -n \
    --arg hostname "$(hostname)" \
    --arg timestamp "$(date -Iseconds)" \
    --arg who "$(who)" \
    --arg w "$(w -h)" \
    --arg last "$(last -n 3)" \
    --arg ssh_accepted "$(journalctl -u ssh --since today | grep Accepted)" \
    --argjson ssh_failed "$(journalctl -u ssh --since today | grep -c 'Failed password')" \
    --arg ssh_failed_ips "$(journalctl -u ssh --since today | grep 'Failed password' | awk '{print $(NF-3)}' | sort | uniq -c | sort -rn | head -3)" \
    --arg sudo_commands "$(journalctl _COMM=sudo --since today | grep COMMAND)" \
    --arg sudo_group "$(getent group sudo)" \
    --arg users "$(grep -vE 'nologin|false' /etc/passwd | cut -d: -f1)" \
    --arg ssh_keys "$(if [ -f "$USER_HOME/.ssh/authorized_keys" ]; then awk '{print $NF}' "$USER_HOME/.ssh/authorized_keys"; fi)" \
    '{
        hostname: $hostname,
        timestamp: $timestamp,
        who: ($who | split("\n") | map(select(length > 0))),
        w: ($w | split("\n") | map(select(length > 0))),
        last: ($last | split("\n") | map(select(length > 0))),
        ssh_accepted: ($ssh_accepted | split("\n") | map(select(length > 0))),
        ssh_failed: $ssh_failed,
        ssh_failed_ips: ($ssh_failed_ips | split("\n") | map(select(length > 0))),
        sudo_commands: ($sudo_commands | split("\n") | map(select(length > 0))),
        sudo_group: $sudo_group,
        users: ($users | split("\n") | map(select(length > 0))),
        ssh_keys: ($ssh_keys | split("\n") | map(select(length > 0)))
    }' > report.json
