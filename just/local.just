set working-directory := ".."

itch-build:
    just itch-build

itch-serve host="127.0.0.1" port="8000":
    just itch-serve {{quote(host)}} {{quote(port)}}

itch-clean:
    just itch-clean
