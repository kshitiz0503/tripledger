import { respond, respondNoContent } from '../../shared/respond.js';
import { presentExpense } from './expense.presenter.js';
import * as expenseService from './expense.service.js';

const presentOne = async (expense) => {
  const lookups = await expenseService.hydrate([expense]);
  return presentExpense(expense, lookups);
};

export const create = async (req, res) => {
  const { expense, isNew } = await expenseService.create({
    trip: req.trip,
    userId: req.user.id,
    input: req.valid.body,
  });
  // A repeated clientId answers 200 with the expense that already exists.
  respond(res, isNew ? 201 : 200, await presentOne(expense));
};

export const list = async (req, res) => {
  const { expenses, meta } = await expenseService.listForTrip({
    tripId: req.trip._id,
    query: req.valid.query,
  });
  const lookups = await expenseService.hydrate(expenses);

  respond(
    res,
    200,
    expenses.map((expense) => presentExpense(expense, lookups)),
    meta,
  );
};

export const get = async (req, res) => {
  respond(res, 200, await presentOne(req.expense));
};

export const update = async (req, res) => {
  const expense = await expenseService.update({
    expense: req.expense,
    trip: req.trip,
    membership: req.membership,
    userId: req.user.id,
    input: req.valid.body,
  });
  respond(res, 200, await presentOne(expense));
};

export const confirm = async (req, res) => {
  const expense = await expenseService.confirm({
    expense: req.expense,
    trip: req.trip,
    userId: req.user.id,
    comment: req.valid.body.comment,
  });
  respond(res, 200, await presentOne(expense));
};

export const dispute = async (req, res) => {
  const expense = await expenseService.dispute({
    expense: req.expense,
    trip: req.trip,
    membership: req.membership,
    userId: req.user.id,
    reason: req.valid.body.reason,
    comment: req.valid.body.comment,
  });
  respond(res, 200, await presentOne(expense));
};

export const remove = async (req, res) => {
  await expenseService.softDelete({
    expense: req.expense,
    trip: req.trip,
    membership: req.membership,
    userId: req.user.id,
    reason: req.valid.body.reason,
  });
  respondNoContent(res);
};

export const activity = async (req, res) => {
  const { expenses, meta } = await expenseService.listActivityForUser({
    userId: req.user.id,
    query: req.valid.query,
  });
  const lookups = await expenseService.hydrate(expenses);

  respond(
    res,
    200,
    expenses.map((expense) => presentExpense(expense, lookups)),
    meta,
  );
};
