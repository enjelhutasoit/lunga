#!/usr/bin/env python3
"""Import only visual assets from a user-supplied, authorized APK/XAPK."""
import argparse
import io
import json
import struct
import zipfile
from pathlib import Path
from xml.etree import ElementTree as ET

PNG = {
    'ReferencePigHero': 'res/drawable/animal_record_background_topbar.png',
    'ReferencePigThumbnail': 'res/drawable/dummyproduct.png',
}
VECTOR = {
    'ReferenceFarmOperations': 'res/drawable/farm_operations.xml',
    'ReferenceFarmRecords': 'res/drawable/farm_records.xml',
    'ReferenceFarmFinance': 'res/drawable/farm_finance.xml',
    'ReferenceHomeIcon': 'res/drawable-anydpi-v24/home_icon.xml',
    'ReferenceRecordsIcon': 'res/drawable-anydpi-v24/record_icon.xml',
    'ReferenceBellIcon': 'res/drawable-anydpi-v24/notification_icon.xml',
    'ReferenceProfileIcon': 'res/drawable-anydpi-v24/profile_icon.xml',
    'ReferenceWalletIcon': 'res/drawable-anydpi-v24/walleticon.xml',
    'ReferenceFilterIcon': 'res/drawable/filter_icon.xml',
    'ReferencePigIcon': 'res/drawable/pigicon.xml',
    'ReferenceHeatIcon': 'res/drawable/heatcheckicon.xml',
}


def u16(b, o):
    return struct.unpack_from('<H', b, o)[0]


def u32(b, o):
    return struct.unpack_from('<I', b, o)[0]


def string_pool(b, o):
    header = u16(b, o + 2)
    count, _, flags, start, _ = struct.unpack_from('<IIIII', b, o + 8)
    result = []
    for i in range(count):
        p = o + start + u32(b, o + header + i * 4)
        if flags & 256:
            def length(offset):
                x = b[offset]
                return (((x & 127) << 8) | b[offset + 1], offset + 2) if x & 128 else (x, offset + 1)
            _, p = length(p)
            n, p = length(p)
            result.append(b[p:p + n].decode('utf-8'))
        else:
            n = u16(b, p)
            p += 2
            if n & 32768:
                n = ((n & 32767) << 16) | u16(b, p)
                p += 2
            result.append(b[p:p + 2 * n].decode('utf-16-le'))
    return result


def vector_svg(b, template=False):
    """Convert the supplied flat Android VectorDrawable paths to SVG."""
    strings = string_pool(b, 8)
    svg = None
    p = 8
    while p + 8 <= len(b):
        kind, header, size = struct.unpack_from('<HHI', b, p)
        if size < 8 or p + size > len(b):
            raise ValueError('Invalid binary XML chunk')
        if kind == 0x102:
            e = p + 16
            name = strings[u32(b, e + 4)]
            start, stride, count = struct.unpack_from('<HHH', b, e + 8)
            attrs = {}
            for i in range(count):
                q = e + start + i * stride
                key = strings[u32(b, q + 4)]
                typ, value = b[q + 15], u32(b, q + 16)
                if typ == 3:
                    attrs[key] = strings[value]
                elif typ == 4:
                    attrs[key] = struct.unpack('<f', struct.pack('<I', value))[0]
                elif typ in (0x1c, 0x1d, 0x1e, 0x1f):
                    attrs[key] = (value & 0xffffff, (value >> 24) / 255 if typ in (0x1c, 0x1e) else 1)
                else:
                    attrs[key] = value
            if name == 'vector':
                w, h = attrs['viewportWidth'], attrs['viewportHeight']
                svg = ET.Element('svg', xmlns='http://www.w3.org/2000/svg', width=str(w), height=str(h), viewBox=f'0 0 {w} {h}')
            elif name == 'path' and svg is not None:
                if set(attrs) - {'pathData', 'fillColor', 'fillAlpha', 'strokeAlpha', 'fillType'}:
                    raise ValueError('Unsupported vector path attributes')
                color, alpha = (0, 1) if template else attrs['fillColor']
                ET.SubElement(svg, 'path', d=attrs['pathData'], fill=f'#{color:06x}', **{
                    'fill-opacity': str(alpha * attrs.get('fillAlpha', 1)),
                    'fill-rule': 'evenodd' if attrs.get('fillType') == 1 else 'nonzero',
                })
            else:
                raise ValueError(f'Unsupported vector element: {name}')
        p += size
    if svg is None or not len(svg):
        raise ValueError('Empty vector')
    return ET.tostring(svg, encoding='utf-8', xml_declaration=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('archive', type=Path)
    parser.add_argument('--output', type=Path, default=Path(__file__).resolve().parents[1] / 'App/ReferenceAssets.xcassets')
    args = parser.parse_args()
    with zipfile.ZipFile(args.archive) as outer:
        data = outer.read('com.breens.phemagri.apk') if args.archive.suffix.lower() == '.xapk' else args.archive.read_bytes()
    with zipfile.ZipFile(io.BytesIO(data)) as apk:
        assets = [(name, 'png', apk.read(path)) for name, path in PNG.items()]
        assets += [(name, 'svg', vector_svg(apk.read(path), template=name.endswith('Icon'))) for name, path in VECTOR.items()]
    args.output.mkdir(parents=True, exist_ok=True)
    info = {'author': 'xcode', 'version': 1}
    (args.output / 'Contents.json').write_text(json.dumps({'info': info}, indent=2) + '\n')
    for name, ext, content in assets:
        folder = args.output / (name + '.imageset')
        folder.mkdir(exist_ok=True)
        filename = 'image.' + ext
        (folder / filename).write_bytes(content)
        manifest = {'images': [{'filename': filename, 'idiom': 'universal'}], 'info': info}
        if ext == 'svg':
            manifest['properties'] = {'preserves-vector-representation': True}
            if name.endswith('Icon'):
                manifest['properties']['template-rendering-intent'] = 'template'
        (folder / 'Contents.json').write_text(json.dumps(manifest, indent=2) + '\n')
        print(f'Imported {name} ({ext}, {len(content)} bytes)')


if __name__ == '__main__':
    main()
