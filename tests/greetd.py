"""A greetd that only pretends, for tests/sign-in-look.sh: greetd.py SOCKET LOG PASSWORD.
It speaks greetd's language (greetd-ipc(7)): a length, then JSON. LOG gets what was asked of it."""
import json, os, socket, struct, sys

path, log, password = sys.argv[1:]
server = socket.socket(socket.AF_UNIX); server.bind(path); server.listen()


def note(text):
    with open(log, "a") as file: print(text, file=file)


while True:
    client, _ = server.accept()
    while head := client.recv(4, socket.MSG_WAITALL):
        asked = json.loads(client.recv(struct.unpack("=I", head)[0], socket.MSG_WAITALL))
        kind, answer = asked["type"], {"type": "success"}
        if kind == "create_session":
            note(f"user {asked['username']}")
            answer = {"type": "auth_message", "auth_message_type": "secret", "auth_message": "Password: "}
        elif kind == "post_auth_message_response":
            right = asked["response"] == password; note("right" if right else "wrong")
            if not right: answer = {"type": "error", "error_type": "auth_error", "description": "no"}
        elif kind == "start_session": note("starts " + " ".join(asked["cmd"]))
        else: note(kind)
        data = json.dumps(answer).encode(); client.sendall(struct.pack("=I", len(data)) + data)
