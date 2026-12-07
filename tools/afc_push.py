# -*- coding: utf-8 -*-
"""맥 → 아이패드 앱 문서 폴더로 파일 넣기 (macOS 기본 MobileDevice.framework 의 house_arrest + AFC).
쓰기: python3 -I afc_push.py <번들ID> <맥 폴더> <아이패드 경로(/Documents/...)> [--list <아이패드 경로>]
USB 또는 와이파이 동기화로 연결·신뢰된 기기 하나에 쓴다. 이미 같은 크기 파일이 있으면 건너뛴다."""
import ctypes, ctypes.util, os, sys, unicodedata
cf = ctypes.CDLL(ctypes.util.find_library('CoreFoundation'))
md = ctypes.CDLL('/System/Library/PrivateFrameworks/MobileDevice.framework/MobileDevice')
V = ctypes.c_void_p
cf.CFStringCreateWithCString.restype = V; cf.CFStringCreateWithCString.argtypes = [V, ctypes.c_char_p, ctypes.c_uint32]
cf.CFRunLoopRunInMode.argtypes = [V, ctypes.c_double, ctypes.c_bool]
cf.CFRunLoopStop.argtypes = [V]; cf.CFRunLoopGetCurrent.restype = V
mode = V.in_dll(cf, 'kCFRunLoopDefaultMode')
def S(s): return cf.CFStringCreateWithCString(None, s.encode(), 0x08000100)
for f in ('AMDeviceConnect', 'AMDeviceValidatePairing', 'AMDeviceStartSession', 'AMDeviceStopSession', 'AMDeviceDisconnect'):
    getattr(md, f).argtypes = [V]
md.AMDeviceCreateHouseArrestService.argtypes = [V, V, V, ctypes.POINTER(V)]
md.AFCDirectoryCreate.argtypes = [V, ctypes.c_char_p]
md.AFCFileRefOpen.argtypes = [V, ctypes.c_char_p, ctypes.c_uint64, ctypes.POINTER(ctypes.c_uint64)]
md.AFCFileRefWrite.argtypes = [V, ctypes.c_uint64, ctypes.c_char_p, ctypes.c_uint32]
md.AFCFileRefClose.argtypes = [V, ctypes.c_uint64]
md.AFCFileRefRead.argtypes = [V, ctypes.c_uint64, ctypes.c_void_p, ctypes.POINTER(ctypes.c_uint32)]
md.AFCConnectionClose.argtypes = [V]
md.AFCDirectoryOpen.argtypes = [V, ctypes.c_char_p, ctypes.POINTER(V)]
md.AFCDirectoryRead.argtypes = [V, V, ctypes.POINTER(ctypes.c_char_p)]
md.AFCDirectoryClose.argtypes = [V, V]
md.AFCFileInfoOpen.argtypes = [V, ctypes.c_char_p, ctypes.POINTER(V)]
md.AFCKeyValueRead.argtypes = [V, ctypes.POINTER(ctypes.c_char_p), ctypes.POINTER(ctypes.c_char_p)]
md.AFCKeyValueClose.argtypes = [V]

class Info(ctypes.Structure): _fields_ = [('dev', V), ('msg', ctypes.c_uint)]
CB = ctypes.CFUNCTYPE(None, ctypes.POINTER(Info), V)

def size_of(afc, path):
    info = V()
    if md.AFCFileInfoOpen(afc, path.encode(), ctypes.byref(info)) != 0: return None
    k, v = ctypes.c_char_p(), ctypes.c_char_p(); size = None
    while md.AFCKeyValueRead(info, ctypes.byref(k), ctypes.byref(v)) == 0 and k.value:
        if k.value == b'st_size': size = int(v.value)
    md.AFCKeyValueClose(info); return size

def listdir(afc, path):
    d = V(); out = []
    if md.AFCDirectoryOpen(afc, path.encode(), ctypes.byref(d)) != 0: return None
    n = ctypes.c_char_p()
    while md.AFCDirectoryRead(afc, d, ctypes.byref(n)) == 0 and n.value:
        if n.value not in (b'.', b'..'): out.append(n.value.decode())
    md.AFCDirectoryClose(afc, d); return out

def pull(afc, src, dst):
    ref = ctypes.c_uint64()
    if md.AFCFileRefOpen(afc, src.encode(), 1, ctypes.byref(ref)) != 0: return -1
    buf = ctypes.create_string_buffer(1 << 16); total = 0
    with open(dst, 'wb') as fh:
        while True:
            n = ctypes.c_uint32(1 << 16)
            if md.AFCFileRefRead(afc, ref.value, buf, ctypes.byref(n)) != 0 or n.value == 0: break
            fh.write(buf.raw[:n.value]); total += n.value
    md.AFCFileRefClose(afc, ref.value); return total

def push(afc, src, dst):
    sent = skipped = 0
    for root, dirs, files in os.walk(src):
        rel = os.path.relpath(root, src)
        rdir = dst if rel == '.' else dst + '/' + unicodedata.normalize('NFC', rel)
        md.AFCDirectoryCreate(afc, rdir.encode())
        for f in files:
            if f.startswith('.'): continue
            lp = os.path.join(root, f); rp = rdir + '/' + unicodedata.normalize('NFC', f)
            if size_of(afc, rp) == os.path.getsize(lp): skipped += 1; continue
            ref = ctypes.c_uint64()
            if md.AFCFileRefOpen(afc, rp.encode(), 3, ctypes.byref(ref)) != 0: print('열기 실패', rp); continue
            with open(lp, 'rb') as fh:
                while True:
                    b = fh.read(1 << 20)
                    if not b: break
                    md.AFCFileRefWrite(afc, ref.value, b, len(b))
            md.AFCFileRefClose(afc, ref.value); sent += 1
    return sent, skipped

def main():
    bundle = sys.argv[1]
    res = {}
    def cb(info, _):
        d = info.contents.dev
        if info.contents.msg != 1 or res: return
        res['busy'] = True
        md.AMDeviceConnect(d); md.AMDeviceValidatePairing(d); md.AMDeviceStartSession(d)
        afc = V()
        rc = md.AMDeviceCreateHouseArrestService(d, S(bundle), None, ctypes.byref(afc))
        res['house_arrest'] = rc
        if rc == 0:
            if sys.argv[2] == '--list':
                res['list'] = listdir(afc, sys.argv[3])
            elif sys.argv[2] == '--pull':
                res['pulled'] = pull(afc, sys.argv[3], sys.argv[4])
            else:
                res['sent'], res['skipped'] = push(afc, sys.argv[2], sys.argv[3])
            md.AFCConnectionClose(afc)
        md.AMDeviceStopSession(d); md.AMDeviceDisconnect(d)
        res.pop('busy', None)
    c = CB(cb); n = V()
    # 와이파이 동기화로 붙은 기기도 찾게
    cf.CFDictionaryCreateMutable.restype = V; cf.CFDictionaryCreateMutable.argtypes = [V, ctypes.c_long, V, V]
    cf.CFDictionarySetValue.argtypes = [V, V, V]
    kd = V.in_dll(cf, 'kCFTypeDictionaryKeyCallBacks'); vd = V.in_dll(cf, 'kCFTypeDictionaryValueCallBacks')
    opts = cf.CFDictionaryCreateMutable(None, 0, ctypes.addressof(kd), ctypes.addressof(vd))
    cf.CFDictionarySetValue(opts, S('NotificationOptionSearchForPairedDevices'), V.in_dll(cf, 'kCFBooleanTrue').value)
    md.AMDeviceNotificationSubscribeWithOptions.argtypes = [CB, ctypes.c_uint, ctypes.c_uint, V, ctypes.POINTER(V), V]
    md.AMDeviceNotificationSubscribeWithOptions(c, 0, 0, None, ctypes.byref(n), opts)
    # 첫 신호를 30초 안에 못 받으면 기기 없음
    deadline = 30.0
    while not res and deadline > 0:
        cf.CFRunLoopRunInMode(mode, 1.0, False); deadline -= 1
    while res.get('busy'):
        cf.CFRunLoopRunInMode(mode, 1.0, False)
    print(res or '기기 없음')
main()
