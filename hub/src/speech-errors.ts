export class SpeechNotConfiguredError extends Error {}

export class SpeechServiceError extends Error {
  constructor(
    readonly status: number,
    message: string,
  ) {
    super(message);
  }
}
