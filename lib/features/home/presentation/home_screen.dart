import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/feedback.dart';
import '../../../core/widgets/app_logo.dart';
import '../../../core/widgets/section_heading.dart';
import '../../auth/state/auth_bloc.dart';

/// Marketing home page, ported from the React client.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _heroKey = GlobalKey();
  final _aboutKey = GlobalKey();
  final _howKey = GlobalKey();
  final _contactKey = GlobalKey();

  bool _menuOpen = false;

  void _scrollTo(GlobalKey key) {
    setState(() => _menuOpen = false);
    final target = key.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeInOutCubic,
    );
  }

  void _startLearning() {
    final authenticated = context.read<AuthBloc>().state.isAuthenticated;
    context.go(authenticated ? '/dashboard' : '/signup');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: Column(
        children: [
          _Navbar(
            menuOpen: _menuOpen,
            onToggleMenu: () => setState(() => _menuOpen = !_menuOpen),
            onHome: () => _scrollTo(_heroKey),
            onAbout: () => _scrollTo(_aboutKey),
            onHowItWorks: () => _scrollTo(_howKey),
            onContact: () => _scrollTo(_contactKey),
            onLogin: () => context.go('/login'),
            onStart: _startLearning,
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  _Hero(
                    key: _heroKey,
                    onStart: _startLearning,
                    onExplore: () => _scrollTo(_aboutKey),
                  ),
                  _AboutSection(key: _aboutKey),
                  _HowItWorksSection(key: _howKey),
                  _CtaSection(onStart: _startLearning),
                  _Footer(
                    key: _contactKey,
                    onHome: () => _scrollTo(_heroKey),
                    onAbout: () => _scrollTo(_aboutKey),
                    onHowItWorks: () => _scrollTo(_howKey),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Navbar extends StatelessWidget {
  const _Navbar({
    required this.menuOpen,
    required this.onToggleMenu,
    required this.onHome,
    required this.onAbout,
    required this.onHowItWorks,
    required this.onContact,
    required this.onLogin,
    required this.onStart,
  });

  final bool menuOpen;
  final VoidCallback onToggleMenu;
  final VoidCallback onHome;
  final VoidCallback onAbout;
  final VoidCallback onHowItWorks;
  final VoidCallback onContact;
  final VoidCallback onLogin;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.navyAlt,
      child: Container(
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.navyBorder)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: SafeArea(
          bottom: false,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 1024;
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1280),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          InkWell(
                            onTap: onHome,
                            child: const AppLogo(light: true, height: 34),
                          ),
                          const Spacer(),
                          if (wide) ...[
                            _NavLink(label: 'Home', onTap: onHome),
                            _NavLink(label: 'About Us', onTap: onAbout),
                            _NavLink(
                              label: 'How It Works',
                              onTap: onHowItWorks,
                            ),
                            _NavLink(label: 'Contact Us', onTap: onContact),
                            const SizedBox(width: 22),
                            TextButton(
                              onPressed: onLogin,
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.white,
                                minimumSize: const Size(0, 40),
                              ),
                              child: const Text('Login'),
                            ),
                            const SizedBox(width: 6),
                            _StartButton(onPressed: onStart),
                          ] else
                            IconButton(
                              onPressed: onToggleMenu,
                              tooltip: 'Toggle menu',
                              icon: Icon(
                                menuOpen
                                    ? Icons.close_rounded
                                    : Icons.menu_rounded,
                                color: AppColors.white,
                              ),
                            ),
                        ],
                      ),
                      if (!wide)
                        AnimatedSize(
                          duration: const Duration(milliseconds: 220),
                          alignment: Alignment.topCenter,
                          child: menuOpen
                              ? Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: Column(
                                    children: [
                                      _MobileNavLink(
                                        label: 'Home',
                                        onTap: onHome,
                                      ),
                                      _MobileNavLink(
                                        label: 'About Us',
                                        onTap: onAbout,
                                      ),
                                      _MobileNavLink(
                                        label: 'How It Works',
                                        onTap: onHowItWorks,
                                      ),
                                      _MobileNavLink(
                                        label: 'Contact Us',
                                        onTap: onContact,
                                      ),
                                      _MobileNavLink(
                                        label: 'Login',
                                        onTap: () {
                                          onToggleMenu();
                                          onLogin();
                                        },
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.only(top: 10),
                                        child: SizedBox(
                                          width: double.infinity,
                                          child: _StartButton(
                                            onPressed: () {
                                              onToggleMenu();
                                              onStart();
                                            },
                                            expanded: true,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _NavLink extends StatefulWidget {
  const _NavLink({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  State<_NavLink> createState() => _NavLinkState();
}

class _NavLinkState extends State<_NavLink> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: widget.onTap,
      onHover: (value) => setState(() => _hovered = value),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Text(
          widget.label,
          style: TextStyle(
            color: _hovered ? AppColors.yellow : AppColors.white,
            fontSize: 14.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _MobileNavLink extends StatelessWidget {
  const _MobileNavLink({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.navyBorder)),
        ),
        child: Center(
          child: Text(
            label,
            style: const TextStyle(color: AppColors.white, fontSize: 14.5),
          ),
        ),
      ),
    );
  }
}

class _StartButton extends StatelessWidget {
  const _StartButton({required this.onPressed, this.expanded = false});

  final VoidCallback onPressed;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.yellow,
        foregroundColor: AppColors.navy,
        minimumSize: Size(expanded ? double.infinity : 0, 42),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
      child: const Text('Start Learning'),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({super.key, required this.onStart, required this.onExplore});

  final VoidCallback onStart;
  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.navy,
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          const Positioned(
            top: -162,
            right: -110,
            child: _DecorationCircle(size: 384),
          ),
          const Positioned(
            bottom: -200,
            left: -147,
            child: _DecorationCircle(size: 384),
          ),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1280),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 56, 24, 64),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 1024;
                    final content = _HeroContent(
                      wide: wide,
                      onStart: onStart,
                      onExplore: onExplore,
                    );
                    if (!wide) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          content,
                          const SizedBox(height: 40),
                          const Center(child: _HeroRafiq()),
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(flex: 11, child: content),
                        const SizedBox(width: 48),
                        const Expanded(flex: 9, child: _HeroRafiq()),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DecorationCircle extends StatelessWidget {
  const _DecorationCircle({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.blue.withValues(alpha: 0.10),
        shape: BoxShape.circle,
      ),
    );
  }
}

class _HeroContent extends StatelessWidget {
  const _HeroContent({
    required this.wide,
    required this.onStart,
    required this.onExplore,
  });

  final bool wide;
  final VoidCallback onStart;
  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            children: [
              const TextSpan(
                text: "Your Child's Journey Into the World of Coding ",
              ),
              TextSpan(
                text: 'Starts Here.',
                style: TextStyle(color: AppColors.blue),
              ),
            ],
          ),
          style: TextStyle(
            color: AppColors.white,
            fontSize: wide ? 42 : 29,
            height: 1.25,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 22),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: const Text(
            'Discover a smarter and more exciting way to learn programming '
            'through interactive lessons, personalized AI assistance, and fun '
            'challenges.',
            style: TextStyle(
              color: AppColors.border,
              fontSize: 15.5,
              height: 1.65,
            ),
          ),
        ),
        const SizedBox(height: 30),
        Wrap(
          spacing: 14,
          runSpacing: 12,
          children: [
            FilledButton(
              onPressed: onStart,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.blue,
                foregroundColor: AppColors.white,
                minimumSize: const Size(0, 52),
                padding: const EdgeInsets.symmetric(horizontal: 26),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                textStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: const Text('Start Learning'),
            ),
            OutlinedButton(
              onPressed: onExplore,
              style: OutlinedButton.styleFrom(
                backgroundColor: AppColors.white,
                foregroundColor: AppColors.blue,
                minimumSize: const Size(0, 52),
                padding: const EdgeInsets.symmetric(horizontal: 26),
                side: BorderSide.none,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                textStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: const Text('Explore Shater'),
            ),
          ],
        ),
      ],
    );
  }
}

class _HeroRafiq extends StatelessWidget {
  const _HeroRafiq();

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 448),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.navyCard,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppColors.navyBorder),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
            decoration: BoxDecoration(
              color: AppColors.navy,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: AppColors.navyBorder),
            ),
            child: const Text(
              "Hi, I'm Rafiq. Your AI Companion!",
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.white,
                fontSize: 14.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Image.asset(
            'assets/images/rafiq.png',
            height: 200,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.high,
          ),
        ],
      ),
    );
  }
}

class _AboutSection extends StatelessWidget {
  const _AboutSection({super.key});

  static const _cards = [
    (
      icon: Icons.laptop_mac_rounded,
      title: 'Interactive Learning',
      description:
          'Learn programming through engaging, hands-on experiences — no dry '
          'lectures or passive videos.',
    ),
    (
      icon: Icons.smart_toy_outlined,
      title: 'AI-Powered Assistance',
      description:
          'Rafiq gives personalized hints and encouragement right when a '
          'learner gets stuck, fostering independence.',
    ),
    (
      icon: Icons.emoji_events_outlined,
      title: 'Gamified Progress',
      description:
          'Earn coding badges, keep learning streaks alive, and unlock creative '
          'mini-projects as skills grow.',
    ),
    (
      icon: Icons.shield_outlined,
      title: 'Safe & Parent-Trusted',
      description:
          'Ad-free workspace with clear weekly parent reports showing concepts '
          'mastered and time spent creating.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.white,
      padding: const EdgeInsets.symmetric(vertical: 64, horizontal: 20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1240),
          child: Column(
            children: [
              const SectionHeading(
                tag: 'Why Shater?',
                title:
                    'Playful for Kids, Structured and Trustworthy for Parents.',
              ),
              const SizedBox(height: 40),
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth >= 1100
                      ? 4
                      : constraints.maxWidth >= 700
                      ? 2
                      : 1;
                  if (columns == 1) {
                    return Column(
                      children: [
                        for (final card in _cards)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: _WhyCard(card: card),
                          ),
                      ],
                    );
                  }
                  final spacing = 20.0;
                  final width =
                      (constraints.maxWidth - spacing * (columns - 1)) /
                      columns;
                  return Wrap(
                    spacing: spacing,
                    runSpacing: spacing,
                    children: [
                      for (final card in _cards)
                        SizedBox(
                          width: width,
                          child: _WhyCard(card: card),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WhyCard extends StatelessWidget {
  const _WhyCard({required this.card});

  final ({IconData icon, String title, String description}) card;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.soft,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderSoft),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
            child: Text(
              card.title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.navy,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x080E2149),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                Icon(card.icon, color: AppColors.blue, size: 34),
                const SizedBox(height: 14),
                Text(
                  card.description,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.slate,
                    fontSize: 13.5,
                    height: 1.55,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HowItWorksSection extends StatelessWidget {
  const _HowItWorksSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.softBlue,
      padding: const EdgeInsets.only(top: 64, bottom: 52),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1140),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                const SectionHeading(
                  tag: 'How it works?',
                  title: 'From First Block to Real Code in Three Steps',
                ),
                const SizedBox(height: 38),
                _StepRow(
                  number: '1',
                  title: 'Build with Blocks',
                  description:
                      'Start with visual programming using drag-and-drop blocks '
                      'and understand coding logic in a fun, simple way.',
                  visual: Image.asset(
                    'assets/images/how_it_works_1.png',
                    fit: BoxFit.contain,
                    height: 260,
                  ),
                ),
                const SizedBox(height: 34),
                const _StepRow(
                  number: '2',
                  title: 'Start Coding',
                  description:
                      'Turn your ideas into real code, learn programming '
                      'languages and create your first projects.',
                  visual: _CodeWindow(),
                  reverse: true,
                ),
                const SizedBox(height: 34),
                _StepRow(
                  number: '3',
                  title: 'Level Up',
                  description:
                      'Complete challenges, earn XP, unlock badges, and collect '
                      'certificates as you grow your skills.',
                  visual: Image.asset(
                    'assets/images/how_it_works_3.png',
                    fit: BoxFit.contain,
                    height: 260,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.number,
    required this.title,
    required this.description,
    required this.visual,
    this.reverse = false,
  });

  final String number;
  final String title;
  final String description;
  final Widget visual;
  final bool reverse;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 900;
        final textCard = _StepTextCard(
          number: number,
          title: title,
          description: description,
        );

        if (!wide) {
          return Column(
            children: [textCard, const SizedBox(height: 22), visual],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              flex: 5,
              child: reverse
                  ? Padding(
                      padding: const EdgeInsets.only(left: 24),
                      child: visual,
                    )
                  : textCard,
            ),
            const SizedBox(width: 24),
            Expanded(
              flex: 5,
              child: reverse
                  ? textCard
                  : Padding(
                      padding: const EdgeInsets.only(left: 24),
                      child: visual,
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _StepTextCard extends StatelessWidget {
  const _StepTextCard({
    required this.number,
    required this.title,
    required this.description,
  });

  final String number;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.blueDeep),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D0E2149),
            blurRadius: 20,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              color: AppColors.blueDeep,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              number,
              style: const TextStyle(
                color: AppColors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.navy,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  description,
                  style: const TextStyle(
                    color: AppColors.slate,
                    fontSize: 13.5,
                    height: 1.55,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CodeWindow extends StatelessWidget {
  const _CodeWindow();

  @override
  Widget build(BuildContext context) {
    const codeStyle = TextStyle(
      fontFamily: 'monospace',
      fontSize: 12.5,
      height: 1.65,
      color: AppColors.borderSoft,
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      decoration: BoxDecoration(
        color: AppColors.navy,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.navyBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x2E0E2149),
            blurRadius: 30,
            offset: Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              for (final color in const [
                Color(0xFFFF5F56),
                Color(0xFFFFBD2E),
                Color(0xFF27C93F),
              ])
                Container(
                  width: 11,
                  height: 11,
                  margin: const EdgeInsets.only(right: 6),
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
              const Spacer(),
              const Text(
                'Practice_01_loops.py',
                style: TextStyle(
                  color: AppColors.yellow,
                  fontSize: 11.5,
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF162E63),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '# Count from 0 to 4',
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12.5,
                    height: 1.65,
                    color: Color(0xFF94A3B8),
                  ),
                ),
                Text(
                  'for number in range(5):\n    print(number)',
                  style: codeStyle,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF162E63),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.lightbulb_outline_rounded,
                      color: AppColors.yellow,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'Rafiq Says:',
                      style: TextStyle(
                        color: AppColors.yellow,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text.rich(
                  TextSpan(
                    children: [
                      const TextSpan(
                        text:
                            "Don't copy and paste! Put your print() line inside "
                            'a ',
                      ),
                      const TextSpan(
                        text: 'for',
                        style: TextStyle(
                          color: AppColors.yellow,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const TextSpan(
                        text: ' loop and tell Python how many times to repeat it.',
                      ),
                    ],
                  ),
                  style: const TextStyle(
                    color: AppColors.border,
                    fontSize: 12,
                    height: 1.55,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CtaSection extends StatelessWidget {
  const _CtaSection({required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.softBlue,
      padding: const EdgeInsets.only(bottom: 50),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
              decoration: BoxDecoration(
                color: AppColors.navy,
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x382958D4),
                    blurRadius: 36,
                    offset: Offset(0, 18),
                  ),
                ],
              ),
              child: Column(
                children: [
                  const Text(
                    'Ready to Build Something Amazing with Rafiq?',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.white,
                      fontSize: 26,
                      height: 1.3,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 14),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: const Text(
                      'Create a free Shater account in under a minute and start '
                      'your first interactive coding quest today.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.border,
                        fontSize: 14.5,
                        height: 1.6,
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  Wrap(
                    spacing: 14,
                    runSpacing: 12,
                    alignment: WrapAlignment.center,
                    children: [
                      FilledButton(
                        onPressed: onStart,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.yellow,
                          foregroundColor: AppColors.navy,
                          minimumSize: const Size(0, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 28),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        child: const Text('Start Learning'),
                      ),
                      OutlinedButton(
                        onPressed: () => context.go('/login'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.white,
                          backgroundColor: Colors.white.withValues(alpha: 0.12),
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.35),
                          ),
                          minimumSize: const Size(0, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 28),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        child: const Text('Log In'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({
    super.key,
    required this.onHome,
    required this.onAbout,
    required this.onHowItWorks,
  });

  final VoidCallback onHome;
  final VoidCallback onAbout;
  final VoidCallback onHowItWorks;

  @override
  Widget build(BuildContext context) {
    const muted = TextStyle(
      color: AppColors.border,
      fontSize: 13.5,
      height: 1.65,
    );

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.navy,
        border: Border(top: BorderSide(color: AppColors.navyLine)),
      ),
      padding: const EdgeInsets.only(top: 56, bottom: 26),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1240),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 768;
                    final brand = Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const AppLogo(light: true, height: 36),
                        const SizedBox(height: 16),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 340),
                          child: const Text(
                            'Interactive AI-powered coding education built to '
                            'spark creativity in children and confidence in '
                            'parents.',
                            style: muted,
                          ),
                        ),
                      ],
                    );
                    final platform = Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _FooterHeading('Platform'),
                        _FooterLink(label: 'Home', onTap: onHome),
                        _FooterLink(label: 'About Us', onTap: onAbout),
                        _FooterLink(label: 'How It Works', onTap: onHowItWorks),
                      ],
                    );
                    final contact = Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _FooterHeading('Contact Us'),
                        const Text(
                          "Questions from parents or schools? We're happy to "
                          'help.',
                          style: muted,
                        ),
                        const SizedBox(height: 14),
                        InkWell(
                          onTap: () => _openSupportEmail(context),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.mail_outline_rounded,
                                color: AppColors.yellow,
                                size: 17,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'shaterEdu@gmail.com',
                                style: TextStyle(
                                  color: AppColors.yellow,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );

                    if (!wide) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          brand,
                          const SizedBox(height: 32),
                          platform,
                          const SizedBox(height: 28),
                          contact,
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 15, child: brand),
                        Expanded(flex: 10, child: platform),
                        Expanded(flex: 12, child: contact),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 36),
                const Divider(color: AppColors.navyLine, height: 1),
                const SizedBox(height: 22),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 20,
                  runSpacing: 10,
                  children: [
                    const Text(
                      '© 2026 Shater Education. All rights reserved.',
                      style: TextStyle(color: AppColors.faint, fontSize: 12.5),
                    ),
                    Wrap(
                      spacing: 20,
                      children: [
                        _LegalLink(
                          label: 'Privacy Policy',
                          onTap: () => context.push('/privacy-policy'),
                        ),
                        _LegalLink(
                          label: 'Terms of Service',
                          onTap: () => context.push('/terms-of-service'),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _openSupportEmail(BuildContext context) async {
  final uri = Uri(
    scheme: 'mailto',
    path: AppConfig.supportEmail,
    queryParameters: {'subject': 'Shater parent support'},
  );

  final launched = await launchUrl(uri);
  if (!launched && context.mounted) {
    showInfoSnackBar(context, 'Email us at ${AppConfig.supportEmail}');
  }
}

class _FooterHeading extends StatelessWidget {
  const _FooterHeading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.white,
          fontSize: 15.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _FooterLink extends StatefulWidget {
  const _FooterLink({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  State<_FooterLink> createState() => _FooterLinkState();
}

class _FooterLinkState extends State<_FooterLink> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: widget.onTap,
      onHover: (value) => setState(() => _hovered = value),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(
          widget.label,
          style: TextStyle(
            color: _hovered ? AppColors.yellow : AppColors.border,
            fontSize: 13.5,
          ),
        ),
      ),
    );
  }
}

class _LegalLink extends StatelessWidget {
  const _LegalLink({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Text(
        label,
        style: const TextStyle(color: AppColors.faint, fontSize: 12.5),
      ),
    );
  }
}
