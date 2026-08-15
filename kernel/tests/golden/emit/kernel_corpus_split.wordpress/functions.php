<?php
add_action('after_setup_theme', function () {
    add_theme_support('title-tag');
    add_theme_support('post-thumbnails');
    add_theme_support('html5', ['search-form', 'comment-form', 'comment-list', 'gallery', 'caption', 'style', 'script']);
    add_theme_support('custom-logo');
    register_nav_menus(['primary' => __('Primary Menu', 'valoric')]);
});
add_action('wp_enqueue_scripts', function () {
    wp_enqueue_style('valoric', get_stylesheet_uri(), [], '1.0.0');
});
?>