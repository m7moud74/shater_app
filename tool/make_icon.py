from PIL import Image

src = Image.open('assets/images/logo.png').convert('RGBA')
alpha = src.split()[-1]
left_region = alpha.crop((0, 0, 470, src.height))
bbox = left_region.getbbox()
print('src', src.size, 'mark bbox', bbox)
mark = src.crop(bbox)

navy = (14, 33, 73, 255)
icon = Image.new('RGBA', (1024, 1024), navy)
scaled = mark.copy()
scaled.thumbnail((700, 700), Image.LANCZOS)
icon.alpha_composite(scaled, ((1024 - scaled.width) // 2, (1024 - scaled.height) // 2))
icon.convert('RGB').save('assets/images/app_icon.png')

foreground = Image.new('RGBA', (1024, 1024), (0, 0, 0, 0))
fg = mark.copy()
fg.thumbnail((560, 560), Image.LANCZOS)
foreground.alpha_composite(fg, ((1024 - fg.width) // 2, (1024 - fg.height) // 2))
foreground.save('assets/images/app_icon_foreground.png')
print('wrote icons', scaled.size, fg.size)
