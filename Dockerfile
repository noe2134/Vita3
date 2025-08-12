# Imagen base oficial de PHP 8.2 con Apache
FROM php:8.2-apache

# Instalar dependencias del sistema necesarias para Laravel y MongoDB
RUN apt-get update && apt-get install -y \
    libzip-dev zip unzip git curl libpng-dev libonig-dev libxml2-dev pkg-config libssl-dev \
    && docker-php-ext-install zip pdo

# Instalar extensión MongoDB para PHP
RUN pecl install mongodb-1.21.1 && docker-php-ext-enable mongodb


# Habilitar mod_rewrite en Apache para Laravel
RUN a2enmod rewrite

# Configurar el DocumentRoot para Laravel
ENV APACHE_DOCUMENT_ROOT /var/www/html/public
RUN sed -ri -e 's!/var/www/html!${APACHE_DOCUMENT_ROOT}!g' /etc/apache2/sites-available/*.conf \
    && sed -ri -e 's!/var/www/!${APACHE_DOCUMENT_ROOT}!g' /etc/apache2/apache2.conf /etc/apache2/conf-available/*.conf

# Copiar el archivo de configuración de Apache para Laravel
COPY ./docker/apache/laravel.conf /etc/apache2/sites-available/000-default.conf

# Copiar el código del proyecto al contenedor
COPY . /var/www/html

# Establecer permisos correctos para storage y cache
RUN chown -R www-data:www-data /var/www/html/storage /var/www/html/bootstrap/cache \
    && chmod -R 775 /var/www/html/storage /var/www/html/bootstrap/cache

# Instalar Composer
COPY --from=composer:latest /usr/bin/composer /usr/bin/composer

ENV COMPOSER_PROCESS_TIMEOUT=2000
# Instalar dependencias de Laravel
WORKDIR /var/www/html
RUN composer install --no-dev --optimize-autoloader

# Cachear configuraciones (sin que truene si no está listo el .env)
RUN php artisan config:clear || true \
    && php artisan route:clear || true \
    && php artisan view:clear || true

# Exponer el puerto 80
EXPOSE 80

# Comando por defecto para iniciar Apache
CMD ["apache2-foreground"]
