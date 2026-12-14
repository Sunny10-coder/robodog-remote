# Security

## Supported versions

| Version | Supported |
| --- | --- |
| 1.0.x | Yes |

The version in `pubspec.yaml` is `1.0.0+1`. No older release has been tagged or published.

## Reporting a vulnerability

Report vulnerabilities privately with [GitHub private vulnerability reporting](https://docs.github.com/en/code-security/how-tos/report-and-fix-a-vulnerability/report-a-vulnerability/privately-reporting-a-security-vulnerability) (Security Advisories):

[https://github.com/Sunny10-coder/robodog-remote/security/advisories/new](https://github.com/Sunny10-coder/robodog-remote/security/advisories/new)

Please do not open a public issue for a security report.

This app sends movement commands to a physical robot. Report in private a bug that keeps sending movement after the joystick is released, after the link reports disconnected, or after an unrecognised voice phrase. A dropped link does not send a stop packet; the app only stops transmitting.
