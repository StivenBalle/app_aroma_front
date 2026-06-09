import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../providers/loyalty_provider.dart';

class LoyaltyScreen extends StatefulWidget {
  const LoyaltyScreen({super.key});

  @override
  State<LoyaltyScreen> createState() => _LoyaltyScreenState();
}

class _LoyaltyScreenState extends State<LoyaltyScreen> {
  @override
  void initState() {
    super.initState();
    // Carga historial real del API al abrir la pantalla
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final api = context.read<ApiClient>();
      context.read<LoyaltyProvider>().loadFromApi(api);
    });
  }

  @override
  Widget build(BuildContext context) {
    final loyalty = context.watch<LoyaltyProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        color: AppColors.gold,
        onRefresh: () => context.read<LoyaltyProvider>()
            .loadFromApi(context.read<ApiClient>()),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              _LoyaltyHeader(loyalty: loyalty),
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionTitle('Canjear puntos'),
                    const SizedBox(height: 14),
                    ...LoyaltyProvider.rewards.map(
                      (r) => _RewardCard(reward: r, loyalty: loyalty),
                    ),
                    const SizedBox(height: 28),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _sectionTitle('Historial de puntos'),
                        if (!loyalty.historyLoaded)
                          const SizedBox(
                            width: 18, height: 18,
                            child: CircularProgressIndicator(
                                color: AppColors.gold, strokeWidth: 2),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (loyalty.history.isEmpty && loyalty.historyLoaded)
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Center(
                          child: Text('Sin movimientos aún',
                              style: TextStyle(
                                  color: AppColors.textHint, fontSize: 13)),
                        ),
                      )
                    else
                      ...loyalty.history.map((t) => _HistoryTile(transaction: t)),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) => Text(title,
      style: const TextStyle(
          fontSize: 18, fontWeight: FontWeight.w700,
          color: AppColors.textPrimary));
}

class _LoyaltyHeader extends StatelessWidget {
  final LoyaltyProvider loyalty;
  const _LoyaltyHeader({required this.loyalty});

  @override
  Widget build(BuildContext context) {
    final tierColor = loyalty.tier == 'Gold'
        ? AppColors.gold
        : loyalty.tier == 'Silver'
            ? AppColors.mountainBlue
            : AppColors.mountainBrown;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 36),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0D0B09), AppColors.espresso, Color(0xFF2C1A08)],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(36)),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: GestureDetector(
                onTap: () => context.pop(),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.espressoMedium,
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: AppColors.gold.withOpacity(0.3), width: 1),
                  ),
                  child: const Icon(Icons.arrow_back_ios_rounded,
                      color: AppColors.goldLight, size: 16),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Icono de copa / nivel
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: tierColor, width: 2),
                color: tierColor.withOpacity(0.12),
              ),
              child: Center(
                child: Text(
                  loyalty.tier == 'Gold'
                      ? '🥇'
                      : loyalty.tier == 'Silver'
                          ? '🥈'
                          : '🥉',
                  style: const TextStyle(fontSize: 36),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Nivel ${loyalty.tier}',
              style: GoogleFonts.bebasNeue(
                  fontSize: 22,
                  color: tierColor,
                  letterSpacing: 2),
            ),
            const SizedBox(height: 4),
            ShaderMask(
              shaderCallback: (b) => AppColors.goldGradient.createShader(b),
              child: Text(
                '${loyalty.points}',
                style: GoogleFonts.bebasNeue(
                    fontSize: 52, color: Colors.white, letterSpacing: 2),
              ),
            ),
            Text('puntos acumulados',
                style: TextStyle(
                    color: AppColors.goldLight.withOpacity(0.7),
                    fontSize: 13)),
            if (loyalty.nextTierPoints > 0) ...[
              const SizedBox(height: 16),
              Text(
                'Te faltan ${loyalty.nextTierPoints} pts para el nivel siguiente',
                style: TextStyle(
                    color: Colors.white.withOpacity(0.6), fontSize: 12),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: loyalty.tier == 'Bronze'
                      ? loyalty.points / 200
                      : (loyalty.points - 200) / 300,
                  backgroundColor: Colors.white12,
                  valueColor:
                      AlwaysStoppedAnimation(tierColor),
                  minHeight: 6,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RewardCard extends StatelessWidget {
  final LoyaltyReward reward;
  final LoyaltyProvider loyalty;
  const _RewardCard({required this.reward, required this.loyalty});

  @override
  Widget build(BuildContext context) {
    final canRedeem = loyalty.points >= reward.pointsCost;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
              color: AppColors.shadow, blurRadius: 6, offset: Offset(0, 2))
        ],
      ),
      child: Row(
        children: [
          Text(reward.icon, style: const TextStyle(fontSize: 32)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(reward.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 15)),
                Text(reward.description,
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 12)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.star_rounded,
                        color: AppColors.gold, size: 14),
                    const SizedBox(width: 3),
                    Text('${reward.pointsCost} pts',
                        style: const TextStyle(
                            color: AppColors.gold,
                            fontWeight: FontWeight.w700,
                            fontSize: 13)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: canRedeem
                ? () => _confirmRedeem(context, reward, loyalty)
                : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                gradient: canRedeem ? AppColors.goldGradient : null,
                color: canRedeem ? null : AppColors.divider,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text('Canjear',
                  style: TextStyle(
                      color:
                          canRedeem ? Colors.white : AppColors.textHint,
                      fontWeight: FontWeight.w700,
                      fontSize: 12)),
            ),
          ),
        ],
      ),
    );
  }

  String _fmtExpiry(DateTime dt) {
    final months = ['ene','feb','mar','abr','may','jun',
                    'jul','ago','sep','oct','nov','dic'];
    return '${dt.day} ${months[dt.month-1]}, '
        '${dt.hour.toString().padLeft(2,'0')}:${dt.minute.toString().padLeft(2,'0')}';
  }

  void _confirmRedeem(
      BuildContext context, LoyaltyReward reward, LoyaltyProvider loyalty) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Canjear recompensa',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
        content: Text(
            '¿Deseas canjear "${reward.name}" por ${reward.pointsCost} puntos?',
            style: const TextStyle(
                color: AppColors.textSecondary, height: 1.5)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar',
                style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              final api = context.read<ApiClient>();
              try {
                final result = await loyalty.redeemRewardApi(api, reward);
                if (!context.mounted) return;
                _showRedemptionSuccess(context, reward, result.code, result.expiresAt);
              } catch (e) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(e.toString().replaceAll('Exception: ', '')),
                    backgroundColor: AppColors.error,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.gold,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Canjear'),
          ),
        ],
      ),
    );
  }

  void _showRedemptionSuccess(
      BuildContext context, LoyaltyReward reward,
      String code, DateTime expiresAt) {

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(reward.icon, style: const TextStyle(fontSize: 48)),
            const SizedBox(height: 12),
            Text('¡${reward.name} canjeado!',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontWeight: FontWeight.w700, fontSize: 18)),
            const SizedBox(height: 8),
            Text(reward.description,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 13)),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.goldContainer,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.gold.withOpacity(0.4)),
              ),
              child: Column(
                children: [
                  const Text('Muestra este código al staff',
                      style: TextStyle(
                          fontSize: 12, color: AppColors.textSecondary)),
                  const SizedBox(height: 10),
                  Text(code,
                      style: GoogleFonts.sourceCodePro(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.espresso,
                          letterSpacing: 3)),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.access_time_rounded,
                          size: 13, color: AppColors.textHint),
                      const SizedBox(width: 4),
                      Text(
                        'Válido por 24 h · expira ${_fmtExpiry(expiresAt)}',
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.textHint),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.gold,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Listo'),
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  final PointsTransaction transaction;
  const _HistoryTile({required this.transaction});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
              color: AppColors.shadow, blurRadius: 4, offset: Offset(0, 1))
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: (transaction.isEarned
                      ? AppColors.success
                      : AppColors.error)
                  .withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              transaction.isEarned
                  ? Icons.add_rounded
                  : Icons.remove_rounded,
              color: transaction.isEarned ? AppColors.success : AppColors.error,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(transaction.description,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 13)),
                Text(_formatDate(transaction.date),
                    style: const TextStyle(
                        color: AppColors.textHint, fontSize: 11)),
              ],
            ),
          ),
          Text(
            '${transaction.isEarned ? "+" : "-"}${transaction.points} pts',
            style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14,
                color: transaction.isEarned
                    ? AppColors.success
                    : AppColors.error),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) {
    final months = [
      'ene', 'feb', 'mar', 'abr', 'may', 'jun',
      'jul', 'ago', 'sep', 'oct', 'nov', 'dic'
    ];
    return '${dt.day} ${months[dt.month - 1]}, ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }
}
