import { ApiError } from '../shared/ApiError.js';

const valueAtPath = (root, path) =>
  path.reduce((node, key) => (node === null || node === undefined ? undefined : node[key]), root);

/** Turns Zod issues into the `fields` map of the error envelope. */
const fieldsFromZod = (error, input) => {
  const fields = {};
  for (const issue of error.issues) {
    if (issue.code === 'unrecognized_keys') {
      for (const key of issue.keys) {
        fields[[...issue.path, key].map(String).join('.')] = 'Unexpected field.';
      }
      continue;
    }
    const key = issue.path.map(String).join('.') || '_';
    const missing = issue.code === 'invalid_type' && valueAtPath(input, issue.path) === undefined;
    fields[key] = missing ? 'Required' : issue.message;
  }
  return fields;
};

/**
 * Express 5 makes `req.query` a getter that cannot be assigned, so cleaned
 * values go to `req.valid` and the raw request objects are never mutated.
 */
export const validate = (schemas) => (req, _res, next) => {
  req.valid = {};
  for (const part of ['params', 'query', 'body']) {
    if (!schemas[part]) continue;
    const result = schemas[part].safeParse(req[part]);
    if (!result.success) {
      throw ApiError.validation(
        'Check the highlighted fields.',
        fieldsFromZod(result.error, req[part]),
      );
    }
    req.valid[part] = result.data;
  }
  next();
};
