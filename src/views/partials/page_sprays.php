<?php

declare(strict_types=1);

?>
<div class="page-sprays" aria-hidden="true">
  <svg class="spray-defs" width="0" height="0" aria-hidden="true" focusable="false">
    <defs><?= spray_svg_symbol_markup() ?></defs>
  </svg>
  <div class="page-spray page-spray--left">
    <?= spray_svg_instance() ?>
  </div>
  <div class="page-spray page-spray--right">
    <?= spray_svg_instance() ?>
  </div>
  <div class="page-spray page-spray--lower">
    <?= spray_svg_instance() ?>
  </div>
</div>
