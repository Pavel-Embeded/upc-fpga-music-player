from pathlib import Path
import json
import tkinter

root = Path(__file__).resolve().parents[1]
script = (root / 'project/program_board.tcl').read_text(encoding='utf-8')

def run(operation, device='EG4X20', fail_at=None):
    interp = tkinter.Tcl()
    events, messages = [], []
    exit_code = None
    interp.setvar('env(DIGITAL_BOARD_ROOT)', root.as_posix())
    interp.setvar('env(DIGITAL_BOARD_OPERATION)', operation)
    interp.setvar('env(DIGITAL_BOARD_CABLE)', '0')
    interp.createcommand('connect_cable', lambda *a: events.append('connect') or '')
    interp.createcommand('list_cable', lambda *a: events.append('list') or '')
    interp.createcommand('read_device_id', lambda *a: events.append('identify') or device)
    def download(*args):
        mode = args[args.index('-mode') + 1]
        events.append(mode)
        assert args[args.index('-bit') + 1] == (root / 'release/student_music_top.bit').as_posix()
        if mode == 'program_spi': assert '-v' in args
        if mode == fail_at: raise tkinter.TclError('simulated hardware failure')
        return ''
    def status(*args):
        events.append('DONE')
        if fail_at == 'DONE': raise tkinter.TclError('simulated DONE failure')
        return ''
    def stop(*args):
        nonlocal exit_code
        exit_code = int(args[0]) if args else 0
        raise tkinter.TclError('mock exit')
    interp.createcommand('download', download)
    interp.createcommand('program_svf', status)
    interp.createcommand('puts', lambda *a: messages.append(a[-1]) or '')
    interp.createcommand('exit', stop)
    try: interp.eval(script)
    except tkinter.TclError: pass
    return exit_code, events, messages

expected = {
    'Program': ['jtag', 'DONE'], 'Verify': ['x_rdbk', 'DONE'],
    'Status': ['DONE'], 'Flash': ['program_spi', 'verify_spi', 'refresh', 'DONE'],
    'VerifyFlash': ['verify_spi', 'DONE'], 'Refresh': ['refresh', 'DONE']
}
for operation, sequence in expected.items():
    code, events, messages = run(operation)
    assert code == 0 and events == ['connect', 'list', 'identify'] + sequence, (operation, code, events)
    assert f'BOARD_{operation}_PASS' in messages
code, events, messages = run('Flash', device='EG4S20')
assert code == 1 and events == ['connect', 'list', 'identify']
assert not any('PASS' in x for x in messages)
for fail_at in ['program_spi', 'verify_spi', 'refresh', 'DONE']:
    code, events, messages = run('Flash', fail_at=fail_at)
    index = expected['Flash'].index(fail_at)
    assert code == 1 and events == ['connect', 'list', 'identify'] + expected['Flash'][:index+1]
    assert 'BOARD_Flash_PASS' not in messages
print(json.dumps({'checks': 11, 'result': 'PASS', 'scope': 'Mocked Tcl operation order, device guard and stop-on-failure; no USB access'}, ensure_ascii=False))
