const String kairosServerAddress = String.fromEnvironment('KAIROS_SERVER_URL', defaultValue: 'https://kairos.novawa.fr');

Uri get kairosServerUri => Uri.parse(kairosServerAddress.endsWith('/') ? kairosServerAddress : '$kairosServerAddress/');

Uri kairosPageUri(String path) => kairosServerUri.resolve(path.startsWith('/') ? path.substring(1) : path);
