import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/menu_model.dart';
import 'common_widgets.dart';

/// Ligne de menu (liste de la semaine / gestion).
class MenuTile extends StatelessWidget {
  final MenuModel menu;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool showService;

  const MenuTile({
    super.key,
    required this.menu,
    this.onTap,
    this.trailing,
    this.showService = true,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (showService)
                      Text(
                        serviceLabel(menu.service).toUpperCase(),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.muted,
                          letterSpacing: 1,
                        ),
                      ),
                    Text(
                      menu.nomPlat,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    if (menu.description.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          menu.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.muted),
                        ),
                      ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Text(
                          formatFcfa(menu.prix),
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        const SizedBox(width: 12),
                        if (!menu.actif)
                          const StatusPill(
                            label: 'Désactivé',
                            color: AppColors.muted,
                            background: Color(0xFFEEEEEE),
                          )
                        else if (menu.disponible)
                          StatusPill(label: '${menu.stockRestant} disponibles')
                        else
                          const StatusPill.error('Épuisé'),
                      ],
                    ),
                  ],
                ),
              ),
              if (trailing != null)
                trailing!
              else if (onTap != null)
                const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
