#!/usr/bin/env python3
"""
Script para crear el ícono de la app Monster Decora
Genera un ícono de radio con fondo degradado naranja
"""

from PIL import Image, ImageDraw

def create_radio_icon(size=1024):
    """Crea un ícono de radio"""
    # Crear imagen con fondo degradado naranja a negro
    img = Image.new('RGB', (size, size), color='#FF5722')
    draw = ImageDraw.Draw(img)

    # Dibujar fondo degradado circular
    for i in range(size // 2):
        alpha = i / (size // 2)
        color_val = int(255 * (1 - alpha * 0.7))
        color = (color_val, int(87 * (1 - alpha * 0.5)), int(34 * (1 - alpha * 0.3)))
        draw.ellipse([i, i, size - i, size - i], fill=color)

    # Parámetros del radio
    center = size // 2
    radio_width = size // 6
    radio_height = size // 3

    # Dibujar cuerpo principal del radio (rectángulo redondeado)
    body_left = center - radio_width
    body_right = center + radio_width
    body_top = center - radio_height // 2
    body_bottom = center + radio_height // 2
    corner_radius = size // 20

    # Fondo del radio (gris oscuro)
    draw.rounded_rectangle(
        [body_left, body_top, body_right, body_bottom],
        radius=corner_radius,
        fill='#424242'
    )

    # Borde del radio
    draw.rounded_rectangle(
        [body_left, body_top, body_right, body_bottom],
        radius=corner_radius,
        outline='white',
        width=size // 80
    )

    # Antena
    antenna_x = body_right - radio_width // 4
    antenna_base_y = body_top
    antenna_top_y = body_top - radio_height // 2
    antenna_width = size // 60

    draw.line(
        [antenna_x, antenna_base_y, antenna_x, antenna_top_y],
        fill='white',
        width=antenna_width
    )

    # Círculo en la punta de la antena
    circle_radius = size // 40
    draw.ellipse(
        [
            antenna_x - circle_radius,
            antenna_top_y - circle_radius,
            antenna_x + circle_radius,
            antenna_top_y + circle_radius
        ],
        fill='#FF5722'
    )

    # Display del radio (pantalla)
    display_margin = size // 30
    display_left = body_left + display_margin
    display_right = body_right - display_margin
    display_top = body_top + display_margin
    display_height = radio_height // 4

    draw.rounded_rectangle(
        [display_left, display_top, display_right, display_top + display_height],
        radius=size // 60,
        fill='#1DE9B6'
    )

    # Líneas de señal en el display
    signal_lines = 3
    line_spacing = (display_right - display_left) // (signal_lines + 1)
    for i in range(signal_lines):
        x = display_left + line_spacing * (i + 1)
        line_height = display_height * (0.4 + 0.2 * i)
        y_start = display_top + (display_height - line_height) // 2
        draw.line(
            [x, y_start, x, y_start + line_height],
            fill='#00796B',
            width=size // 200
        )

    # Botones/perillas
    knob_y = display_top + display_height + display_margin * 2
    knob_radius = size // 25

    # Botón izquierdo (volumen)
    knob1_x = body_left + radio_width // 3
    draw.ellipse(
        [knob1_x - knob_radius, knob_y - knob_radius,
         knob1_x + knob_radius, knob_y + knob_radius],
        fill='#FF5722',
        outline='white',
        width=size // 150
    )

    # Línea en el botón de volumen
    draw.line(
        [knob1_x, knob_y - knob_radius // 2, knob1_x, knob_y],
        fill='white',
        width=size // 150
    )

    # Botón derecho (tuning)
    knob2_x = body_right - radio_width // 3
    draw.ellipse(
        [knob2_x - knob_radius, knob_y - knob_radius,
         knob2_x + knob_radius, knob_y + knob_radius],
        fill='#FF5722',
        outline='white',
        width=size // 150
    )

    # Línea en el botón de tuning
    draw.line(
        [knob2_x, knob_y - knob_radius // 2, knob2_x, knob_y],
        fill='white',
        width=size // 150
    )

    return img

if __name__ == '__main__':
    # Crear el ícono
    icon = create_radio_icon(1024)

    # Guardar en la carpeta assets
    output_path = 'assets/app_icon.png'
    icon.save(output_path, 'PNG')
    print(f'✓ Ícono creado: {output_path}')
