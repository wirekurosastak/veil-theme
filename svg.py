"""Small helpers shared by the scripts that write the graphics."""
import gzip, os


def num(*values):
    """Numbers for an SVG path, without needless zeros"""
    return ' '.join(f'{v:.3f}'.rstrip('0').rstrip('.') for v in values)


def box(x, y, w, h):
    return f'M {num(x, y)} H {num(x + w)} V {num(y + h)} H {num(x)} Z'


def save(path, content):
    """Writes an .svgz. No time stamp inside: the same input gives the same file."""
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'wb') as f, gzip.GzipFile('', 'wb', fileobj=f, mtime=0) as z:
        z.write(content if isinstance(content, bytes) else content.encode())
