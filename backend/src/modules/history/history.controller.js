import { respond } from '../../shared/respond.js';
import { presentHistoryEntry } from './history.presenter.js';
import * as historyService from './history.service.js';

export const list = async (req, res) => {
  const { entries, usersById } = await historyService.listForExpense({
    expenseId: req.expense._id,
  });

  respond(
    res,
    200,
    entries.map((entry) => presentHistoryEntry(entry, usersById)),
  );
};

export const addComment = async (req, res) => {
  const { entry, usersById } = await historyService.addComment({
    expense: req.expense,
    trip: req.trip,
    actorId: req.user.id,
    text: req.valid.body.text,
  });

  respond(res, 201, presentHistoryEntry(entry, usersById));
};
